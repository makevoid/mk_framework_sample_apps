# frozen_string_literal: true

module SampleApp33
  module Desk
    def self.read(request)
      input = [:neighborhood_id, :revision_id, :run_id, :compare_id].to_h { |key| [key, request.input.integer(key, default: 0, min: 0)] }.reject { |_k, v| v.zero? }
      input[:interval] = request.input.integer(:interval, default: 0, min: 0, max: 23) if request.params.key?('interval')
      Catalog.transaction { workspace(input) }
    end

    def self.workspace(input)
      neighborhood = input[:neighborhood_id] ? Catalog.find(:neighborhoods, input[:neighborhood_id]) : DB[:neighborhoods].order(:id).first
      base = { neighborhoods: Catalog.rows(:neighborhoods), neighborhood: neighborhood, revisions: [], revision: nil, runs: [], run: nil, map: nil }
      return base unless neighborhood

      revisions = Catalog.rows(:scenario_revisions, neighborhood_id: neighborhood[:id])
      revision = selected(:scenario_revisions, input[:revision_id], neighborhood[:id], revisions.last)
      run = selected(:simulation_runs, input[:run_id], neighborhood[:id])
      base.merge(revisions: revisions, revision: revision, runs: Catalog.rows(:simulation_runs, neighborhood_id: neighborhood[:id]), run: run)
          .merge(run ? frozen(run, input) : working(revision))
    end

    def self.selected(table, id, neighborhood_id, fallback = nil)
      row = id ? Catalog.find(table, id) : fallback
      scoped!(row, neighborhood_id) if row
      row
    end

    def self.scoped!(row, id)
      raise MK::Conflict, 'Choose a record from this neighborhood.' unless row[:neighborhood_id] == id
    end

    def self.working(revision)
      data = revision && Scenario.manifest(revision)
      { map: data, errors: data ? Scenario.errors(data) : [], intervals: [], selected_interval: nil, ledger: [], tasks: [], comparison: nil }
    end

    def self.frozen(run, input)
      intervals = Catalog.rows(:interval_states, run_id: run[:id])
      number = input.fetch(:interval, run[:interval] - 1)
      Catalog.integer!(number, 0, run[:interval] - 1, 'Resolved hour') if input.key?(:interval)
      selected = intervals.find { |row| row[:number] == number }
      { map: JSON.parse(run[:manifest], symbolize_names: true), errors: [], intervals: intervals, selected_interval: selected,
        ledger: selected ? Catalog.rows(:energy_ledger_entries, interval_id: selected[:id]) : [],
        tasks: selected ? Catalog.rows(:task_states, interval_id: selected[:id]) : [],
        comparison: input[:compare_id] ? compare(run, Catalog.find(:simulation_runs, input[:compare_id])) : nil }
    end

    def self.supply_signature(run)
      data = JSON.parse(run[:manifest], symbolize_names: true)
      data[:generators].map { |g| [g[:key], JSON.parse(data[:profiles].find { |p| p[:generator_id] == g[:id] }[:units])] }.sort
    end

    def self.compare(first, second)
      scoped!(second, first[:neighborhood_id])
      one, two = [first, second].map { |run| Catalog.rows(:interval_states, run_id: run[:id]) }
      same_supply = supply_signature(first) == supply_signature(second)
      same_horizon = one.length == two.length && !one.empty?
      { other: second, same_supply: same_supply, same_horizon: same_horizon, same_inputs: same_supply && same_horizon,
        first: summary(first, one), second: summary(second, two), first_intervals: one, second_intervals: two }
    end

    def self.summary(run, intervals)
      totals = [:generation, :delivered, :loss, :curtailment, :fixed_unmet, :task_unmet].to_h { |key| [key, intervals.sum { |row| row[key] }] }
      initial = JSON.parse(run[:manifest])['battery']['initial_units']
      totals.merge(intervals: intervals.length, opening: initial, closing: intervals.last&.fetch(:closing) || initial)
    end
  end
end
