# frozen_string_literal: true

require 'digest'
module SampleApp31
  module Scenario
    POLICY = 'topological-priority-v1'
    def self.manifest(revision)
      nodes = Catalog.rows(:water_nodes, revision_id: revision[:id])
      channels = Catalog.rows(:channels, revision_id: revision[:id])
      node_ids = nodes.map { |n| n[:id] }
      channel_ids = channels.map { |c| c[:id] }
      { policy: POLICY, network: Catalog.find(:networks, revision[:network_id]), revision: revision, nodes: nodes, channels: channels,
        reservoirs: DB[:reservoirs].where(node_id: node_ids).order(:id).all,
        demands: DB[:demand_profiles].where(node_id: node_ids).order(:id).all,
        allocations: DB[:allocation_rules].where(channel_id: channel_ids).order(:id).all,
        order: Topology.order(nodes, channels) }
    end

    def self.errors(data)
      errors = []
      errors << 'Add at least one source and one consumer.' unless ['source', 'consumer'].all? { |kind| data[:nodes].any? { |n| n[:kind] == kind } }
      errors.concat(missing_configuration(data, 'reservoir', :reservoirs, 'storage'))
      errors.concat(missing_configuration(data, 'consumer', :demands, 'demand'))
      errors
    end

    def self.missing_configuration(data, kind, table, label)
      data[:nodes].select { |node| node[:kind] == kind }.filter_map do |node|
        "Configure #{label} for #{node[:name]}." if data[table].none? { |row| row[:node_id] == node[:id] }
      end
    end

    def self.start(input)
      revision = Catalog.find(:scenario_revisions, input[:id])
      Catalog.version!(revision, input)
      data = manifest(revision)
      issues = errors(data)
      raise MK::Conflict, issues.join(' ') unless issues.empty?

      text = JSON.generate(Output.json(data))
      SimulationRun.create(network_id: revision[:network_id], revision_id: revision[:id], title: input[:title], manifest: text,
                           fingerprint: Digest::SHA256.hexdigest(text)).values
    end

    def self.branch(input)
      run = Catalog.find(:simulation_runs, input[:id])
      source = JSON.parse(run[:manifest], symbolize_names: true)
      revision = ScenarioRevision.create(network_id: run[:network_id], title: input[:title], description: "Branched from #{run[:title]} with its original starting storage.")
      nodes = copy_nodes(source, revision.id)
      channels = copy_channels(source, revision.id, nodes)
      source[:allocations].each { |row| AllocationRule.create(channel_id: channels[row[:channel_id]], priority: row[:priority]) }
      revision.values
    end

    def self.copy_channels(source, revision_id, nodes)
      source[:channels].to_h do |row|
        copy = Channel.create(row.slice(*Catalog::SCHEMAS[:channels].keys).merge(revision_id: revision_id, from_node_id: nodes[row[:from_node_id]],
                                                                                 to_node_id: nodes[row[:to_node_id]]))
        [row[:id], copy.id]
      end
    end

    def self.copy_nodes(source, revision_id)
      ids = source[:nodes].to_h do |row|
        copy = WaterNode.create(row.slice(*Catalog::SCHEMAS[:water_nodes].keys).merge(revision_id: revision_id))
        [row[:id], copy.id]
      end
      source[:reservoirs].each { |row| Reservoir.create(node_id: ids[row[:node_id]], capacity: row[:capacity], initial_units: row[:initial_units]) }
      source[:demands].each { |row| DemandProfile.create(node_id: ids[row[:node_id]], units: row[:units]) }
      ids
    end
  end
end
