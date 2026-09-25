# frozen_string_literal: true

module SampleApp28
  module RunFlow
    INPUT = { action: String, id: Integer, version: Integer, world_id: Integer, rule_revision_id: Integer, scenario_id: Integer,
              title: String, seed: Integer, turn_number: Integer, kind: String, cell_id: Integer, species_id: Integer, value: Integer, reason: String }.freeze
    ACTIONS = [:freeze, :start, :advance, :branch, :intervene].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a Biome action.' unless ACTIONS.include?(action)

      Catalog.transaction { { record: public_send(action, input) } }
    end

    def self.freeze(input) = Scenario.freeze(input)

    def self.start(input)
      scenario = Catalog.find(:scenario_snapshots, input[:scenario_id])
      Catalog.integer!(input[:seed], 0, 2_147_483_647, 'Random seed')
      run = Run.create(input.slice(:scenario_id, :title, :seed))
      state = Scenario.initial(JSON.parse(scenario[:manifest]))
      persist(run.id, 0, state)
      run.values
    end

    def self.persist(run_id, number, state)
      TurnState.create(run_id: run_id, number: number, state: JSON.generate(state), fingerprint: Scenario.fingerprint(state))
    end

    def self.advance(input)
      run = Catalog.find(:runs, input[:id])
      Catalog.version!(run, input)
      raise MK::Conflict, 'This turn has already advanced. Reload the run.' unless input[:turn_number] == run[:current_turn]
      raise MK::Conflict, 'This miniature experiment is limited to 120 seasons.' if run[:current_turn] >= 120

      number = run[:current_turn] + 1
      result = simulate(run, number)
      turn = persist(run[:id], number, result[:state])
      result[:events].each { |event| PopulationEvent.create(event.merge(turn_id: turn.id)) }
      Run[run[:id]].update(current_turn: number, version: run[:version] + 1).values
    end

    def self.simulate(run, number)
      scenario = Catalog.find(:scenario_snapshots, run[:scenario_id])
      previous = DB[:turn_states][run_id: run[:id], number: run[:current_turn]]
      interventions = DB[:interventions].where(run_id: run[:id], turn_number: number).order(:id).all
      manifest = JSON.parse(scenario[:manifest])
      raise MK::Conflict, 'This scenario uses an unsupported simulation version.' unless manifest['algorithm'] == Scenario::ALGORITHM

      Simulation.new(manifest, JSON.parse(previous[:state]), run[:seed], number).advance(interventions)
    end

    def self.branch(input)
      parent = Catalog.find(:runs, input[:id])
      Catalog.version!(parent, input)
      point = DB[:turn_states][run_id: parent[:id], number: input[:turn_number]] or raise MK::NotFound, 'Choose an existing parent season.'
      child = Run.create(title: input[:title], scenario_id: parent[:scenario_id], seed: parent[:seed], parent_id: parent[:id],
                         branch_turn: point[:number], current_turn: point[:number])
      persist(child.id, point[:number], JSON.parse(point[:state]))
      child.values
    end

    def self.intervene(input)
      run = Catalog.find(:runs, input[:id])
      Catalog.version!(run, input)
      raise MK::Conflict, 'The run has reached its 120-season limit.' if run[:current_turn] >= 120
      raise MK::BadRequest, 'Choose population or shortage.' unless ['population', 'shortage'].include?(input[:kind])

      input = intervention_input(run, input)
      number = run[:current_turn] + 1
      existing = DB[:interventions].where(run_id: run[:id], turn_number: number)
      raise MK::Conflict, 'At most 12 interventions may be queued for one season.' if existing.count >= 12

      record = Intervention.create(input.slice(:kind, :cell_id, :species_id, :value, :reason).merge(run_id: run[:id], turn_number: number)).values
      Run[run[:id]].update(version: run[:version] + 1)
      record
    end

    def self.intervention_input(run, input)
      manifest = JSON.parse(Catalog.find(:scenario_snapshots, run[:scenario_id])[:manifest])
      if input[:kind] == 'population'
        validate_population!(manifest, input)
      else
        Catalog.integer!(input[:value], 0, 100, 'Producer food remaining percent')
        return input.reject { |key, _| [:cell_id, :species_id].include?(key) }
      end
      input
    end

    def self.validate_population!(manifest, input)
      cell = manifest['cells'].find { |c| c['id'] == input[:cell_id] }
      species = manifest['species'].find { |s| s['id'] == input[:species_id] }
      raise MK::BadRequest, 'Select a cell and species from the frozen scenario.' unless cell && species

      Catalog.integer!(input[:value], 0, Scenario.capacity(cell, species, manifest['rules']), 'Population')
    end
  end
end
