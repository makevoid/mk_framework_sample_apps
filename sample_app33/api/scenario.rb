# frozen_string_literal: true

require 'digest'
module SampleApp33
  module Scenario
    POLICY = 'priority-supply-first-v1'
    def self.manifest(revision)
      generators = Catalog.rows(:generators, revision_id: revision[:id])
      loads = Catalog.rows(:loads, revision_id: revision[:id])
      { policy: POLICY, interval_minutes: 60, neighborhood: Catalog.find(:neighborhoods, revision[:neighborhood_id]), revision: revision,
        generators: generators, profiles: DB[:supply_profiles].where(generator_id: generators.map { |g| g[:id] }).order(:id).all,
        loads: loads, windows: DB[:task_windows].where(load_id: loads.map { |l| l[:id] }).order(:id).all,
        battery: DB[:battery_definitions][revision_id: revision[:id]], dispatch: DB[:dispatch_policies][revision_id: revision[:id]],
        schedules: Catalog.rows(:battery_schedules, revision_id: revision[:id]) }
    end

    def self.errors(data)
      issues = []
      issues << 'Add at least one generator.' if data[:generators].empty?
      issues << 'Add at least one load.' if data[:loads].empty?
      issues << 'Configure one shared battery.' unless data[:battery]
      issues << 'Configure the dispatch reserve policy.' unless data[:dispatch]
      issues + missing_profiles(data) + missing_windows(data)
    end

    def self.missing_profiles(data)
      data[:generators].filter_map { |g| "Add a supply profile for #{g[:name]}." if data[:profiles].none? { |p| p[:generator_id] == g[:id] } }
    end

    def self.missing_windows(data)
      data[:loads].select { |l| l[:kind] == 'flexible' }.filter_map do |load|
        "Add a task window for #{load[:name]}." if data[:windows].none? { |w| w[:load_id] == load[:id] }
      end
    end

    def self.preflight(data)
      issues = errors(data)
      raise MK::Conflict, issues.join(' ') unless issues.empty?

      simulation = Simulation.new(data)
      24.times { |number| simulation.advance(number) }
    end

    def self.start(input)
      revision = Catalog.find(:scenario_revisions, input[:id])
      Catalog.version!(revision, input)
      data = manifest(revision)
      preflight(data)
      text = JSON.generate(Output.json(data))
      SimulationRun.create(neighborhood_id: revision[:neighborhood_id], revision_id: revision[:id], title: input[:title], manifest: text,
                           fingerprint: Digest::SHA256.hexdigest(text)).values
    end

    def self.branch(input)
      run = Catalog.find(:simulation_runs, input[:id])
      source = JSON.parse(run[:manifest], symbolize_names: true)
      revision = ScenarioRevision.create(neighborhood_id: run[:neighborhood_id], parent_run_id: run[:id], title: input[:title],
                                         description: "Branched from #{run[:title]} with the original starting storage and frozen profiles.")
      copy_generators(source, revision.id)
      copy_loads(source, revision.id)
      copy_storage(source, revision.id)
      revision.values
    end

    def self.copy_storage(source, revision_id)
      BatteryDefinition.create(source[:battery].slice(*Catalog::SCHEMAS[:battery_definitions].keys).merge(revision_id: revision_id))
      DispatchPolicy.create(source[:dispatch].slice(*Catalog::SCHEMAS[:dispatch_policies].keys).merge(revision_id: revision_id))
      source[:schedules].each { |row| BatterySchedule.create(row.slice(*Catalog::SCHEMAS[:battery_schedules].keys).merge(revision_id: revision_id)) }
    end

    def self.copy_generators(source, revision_id)
      source[:generators].each do |row|
        copy = Generator.create(row.slice(*Catalog::SCHEMAS[:generators].keys).merge(revision_id: revision_id))
        profile = source[:profiles].find { |p| p[:generator_id] == row[:id] }
        SupplyProfile.create(generator_id: copy.id, units: profile[:units])
      end
    end

    def self.copy_loads(source, revision_id)
      source[:loads].each do |row|
        copy = Load.create(row.slice(*Catalog::SCHEMAS[:loads].keys).merge(revision_id: revision_id))
        window = source[:windows].find { |w| w[:load_id] == row[:id] }
        TaskWindow.create(window.slice(*Catalog::SCHEMAS[:task_windows].keys).merge(load_id: copy.id)) if window
      end
    end
  end
end
