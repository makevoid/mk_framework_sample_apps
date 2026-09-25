# frozen_string_literal: true

module SampleApp31
  module RunFlow
    INPUT = { action: String, id: Integer, version: Integer, title: String, inputs: String }.freeze
    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      Catalog.transaction do
        result = case input[:action]
                 when 'start' then Scenario.start(input)
                 when 'branch' then Scenario.branch(input)
                 when 'advance' then advance(input)
                 when 'finish' then finish(input)
                 else raise MK::BadRequest, 'Choose start, branch, advance or finish.'
                 end
        { record: result }
      end
    end

    def self.active!(input)
      run = Catalog.find(:simulation_runs, input[:id])
      Catalog.version!(run, input)
      raise MK::Conflict, 'This run is finished.' unless run[:status] == 'running'
      raise MK::Conflict, 'A run supports at most 120 turns.' if run[:turn] >= 120

      run
    end

    def self.source_inputs(text, map)
      begin
        data = JSON.parse(text.to_s)
      rescue JSON::ParserError
        raise MK::BadRequest, 'Source inputs must be a JSON object of whole water units.'
      end
      keys = map[:nodes].select { |n| n[:kind] == 'source' }.map { |n| n[:key] }.sort
      raise MK::BadRequest, 'Supply every source key exactly once, with zero for no inflow.' unless data.is_a?(Hash) && data.keys.sort == keys

      data.each_value { |value| Catalog.integer!(value, 0, 1_000_000, 'Source inflow') }
      data.sort.to_h
    end

    def self.opening(run, map)
      return map[:reservoirs].to_h { |r| [map[:nodes].find { |n| n[:id] == r[:node_id] }[:key], r[:initial_units]] } if run[:turn].zero?

      previous = DB[:turn_inputs][run_id: run[:id], number: run[:turn]]
      Catalog.rows(:storage_states, turn_id: previous[:id]).to_h { |s| [s[:node_key], s[:closing]] }
    end

    def self.advance(input)
      run = active!(input)
      map = JSON.parse(run[:manifest], symbolize_names: true)
      inflows = source_inputs(input[:inputs], map)
      simulation = Simulation.new(map, opening(run, map), inflows)
      result = simulation.advance
      turn = TurnInput.create(result.merge(run_id: run[:id], number: run[:turn] + 1, inputs: JSON.generate(inflows)))
      persist_details(turn.id, simulation)
      SimulationRun[run[:id]].update(turn: turn.number, version: run[:version] + 1, status: turn.number == 120 ? 'finished' : 'running')
      turn.values
    end

    def self.persist_details(turn_id, simulation)
      simulation.flows.each { |row| FlowEntry.create(row.merge(turn_id: turn_id)) }
      simulation.storages.each { |row| StorageState.create(row.merge(turn_id: turn_id)) }
      simulation.shortages.each { |row| ShortageEvent.create(row.merge(turn_id: turn_id)) }
    end

    def self.finish(input)
      run = active!(input)
      raise MK::Conflict, 'Resolve at least one turn before finishing.' if run[:turn].zero?

      SimulationRun[run[:id]].update(status: 'finished', version: run[:version] + 1).values
    end
  end
end
