# frozen_string_literal: true

module SampleApp28
  module Observatory
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all
    def self.ids(records) = records.map { |record| record[:id] }

    def self.load(request)
      worlds = rows(:worlds)
      world_id = request.input.integer(:world_id, default: worlds.first&.fetch(:id) || 0, min: 0)
      run_id = request.input.integer(:run_id, default: 0, min: 0)
      return { worlds: worlds, world: nil } if world_id.zero?

      Catalog.transaction { workspace(Catalog.find(:worlds, world_id), run_id).merge(worlds: worlds) }
    end

    def self.workspace(world, run_id)
      scenarios = rows(:scenario_snapshots, world_id: world[:id])
      runs = rows(:runs, scenario_id: ids(scenarios))
      selected = run_id.zero? ? runs.last : runs.find { |run| run[:id] == run_id }
      raise MK::NotFound, 'This run is outside the selected world.' if !run_id.zero? && !selected

      { world: world, scenarios: scenarios, runs: runs, run: selected }.merge(world_records(world[:id])).merge(run_records(selected, runs))
    end

    def self.world_records(world_id)
      { cells: rows(:habitat_cells, world_id: world_id), species: rows(:species, world_id: world_id),
        feeding: rows(:feeding_rules, world_id: world_id), rules: rows(:rule_revisions, world_id: world_id) }
    end

    def self.run_records(selected, runs)
      return { turns: [], events: [], interventions: [], comparable: [], series: [] } unless selected

      turns = DB[:turn_states].where(run_id: selected[:id]).order(:number).all
      comparable = runs.select { |run| run[:scenario_id] == selected[:scenario_id] && run[:seed] == selected[:seed] }
      { turns: turns, events: rows(:population_events, turn_id: ids(turns)), interventions: rows(:interventions, run_id: selected[:id]),
        comparable: comparable, series: comparison_series(comparable) }
    end

    def self.comparison_series(runs)
      DB[:turn_states].where(run_id: ids(runs)).order(:run_id, :number).all.map do |turn|
        totals = JSON.parse(turn[:state]).values.each_with_object(Hash.new(0)) { |cell, memo| cell.each { |id, count| memo[id] += count } }
        { run_id: turn[:run_id], number: turn[:number], totals: totals, fingerprint: turn[:fingerprint] }
      end
    end
  end
end
