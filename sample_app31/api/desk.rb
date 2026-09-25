# frozen_string_literal: true

module SampleApp31
  module Desk
    def self.read(request)
      input = [:network_id, :revision_id, :run_id, :compare_id].to_h { |key| [key, request.input.integer(key, default: 0, min: 0)] }.reject { |_k, v| v.zero? }
      input[:turn] = request.input.integer(:turn, default: 0, min: 0, max: 120) if request.params.key?('turn')
      Catalog.transaction { workspace(input) }
    end

    def self.workspace(input)
      network = input[:network_id] ? Catalog.find(:networks, input[:network_id]) : DB[:networks].order(:id).first
      base = { networks: Catalog.rows(:networks), network: network, revisions: [], revision: nil, runs: [], run: nil, map: nil }
      return base unless network

      read_network(base, input)
    end

    def self.read_network(base, input)
      revisions = Catalog.rows(:scenario_revisions, network_id: base[:network][:id])
      revision = selected(:scenario_revisions, input[:revision_id], base[:network][:id], revisions.last)
      runs = Catalog.rows(:simulation_runs, network_id: base[:network][:id])
      run = selected(:simulation_runs, input[:run_id], base[:network][:id])
      data = run ? frozen(run, input) : working(revision)
      base.merge(revisions: revisions, revision: revision, runs: runs, run: run).merge(data)
    end

    def self.selected(table, id, network_id, fallback = nil)
      row = id ? Catalog.find(table, id) : fallback
      scoped!(row, :network_id, network_id) if row
      row
    end

    def self.frozen(run, input)
      { map: JSON.parse(run[:manifest], symbolize_names: true), errors: [] }.merge(results(run, input))
    end

    def self.working(revision)
      map = revision && Scenario.manifest(revision)
      { map: map, errors: map ? Scenario.errors(map) : [], turns: [], selected_turn: nil }
    end

    def self.scoped!(row, field, id)
      raise MK::Conflict, 'This record belongs to a different network.' unless row[field] == id
    end

    def self.results(run, input)
      turns = Catalog.rows(:turn_inputs, run_id: run[:id])
      number = input.fetch(:turn, run[:turn])
      Catalog.integer!(number, 0, run[:turn], 'Turn')
      selected = number.zero? ? nil : turns.find { |t| t[:number] == number }
      result = { turns: turns, selected_turn: selected, flows: [], storage: [], shortages: [], comparison: nil }
      if selected
        result.merge!(flows: Catalog.rows(:flow_entries, turn_id: selected[:id]), storage: Catalog.rows(:storage_states, turn_id: selected[:id]),
                      shortages: Catalog.rows(:shortage_events, turn_id: selected[:id]))
      end
      result[:comparison] = compare(run, Catalog.find(:simulation_runs, input[:compare_id])) if input[:compare_id]
      result
    end

    def self.compare(first, second)
      scoped!(second, :network_id, first[:network_id])
      one, two = [first, second].map { |r| Catalog.rows(:turn_inputs, run_id: r[:id]) }
      same_inputs = !one.empty? && one.map { |t| t[:inputs] } == two.map { |t| t[:inputs] }
      { other: second, same_inputs: same_inputs, first: summary(one), second: summary(two) }
    end

    def self.summary(turns)
      totals = [:inflow, :delivered, :lost, :spilled, :shortage].to_h { |key| [key, turns.sum { |turn| turn[key] }] }
      totals.merge(turns: turns.length, closing: turns.last&.fetch(:closing) || 0)
    end
  end
end
