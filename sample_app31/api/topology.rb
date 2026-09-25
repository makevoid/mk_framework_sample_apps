# frozen_string_literal: true

module SampleApp31
  module Topology
    def self.order(nodes, channels)
      indegree = nodes.to_h { |node| [node[:id], 0] }
      channels.each { |edge| indegree[edge[:to_node_id]] += 1 }
      available = nodes.select { |n| indegree[n[:id]].zero? }.sort_by { |n| n[:key] }
      result = []
      until available.empty?
        node = available.shift
        result << node[:id]
        next_nodes(nodes, channels, node, indegree, available)
        available.sort_by! { |n| n[:key] }
      end
      raise MK::Conflict, 'This channel creates a cycle. Water must travel through an acyclic directed network.' unless result.length == nodes.length

      result
    end

    def self.next_nodes(nodes, channels, node, indegree, available)
      channels.select { |e| e[:from_node_id] == node[:id] }.each do |edge|
        indegree[edge[:to_node_id]] -= 1
        available << nodes.find { |n| n[:id] == edge[:to_node_id] } if indegree[edge[:to_node_id]].zero?
      end
    end

    def self.channel!(input, old)
      endpoints!(input)
      edges = Catalog.rows(:channels, revision_id: input[:revision_id]).reject { |e| old && e[:id] == old[:id] }
      raise MK::Conflict, 'A scenario supports at most 64 channels.' if edges.length >= 64

      order(Catalog.rows(:water_nodes, revision_id: input[:revision_id]), edges + [input])
    end

    def self.endpoints!(input)
      from = Catalog.find(:water_nodes, input[:from_node_id])
      to = Catalog.find(:water_nodes, input[:to_node_id])
      raise MK::Conflict, 'Both endpoints must belong to this scenario.' unless [from, to].all? { |n| n[:revision_id] == input[:revision_id] }
      raise MK::Conflict, 'A channel needs different endpoints.' if from[:id] == to[:id]
      raise MK::Conflict, 'Consumers are terminal nodes; sources have no incoming channels.' if from[:kind] == 'consumer' || to[:kind] == 'source'
    end
  end
end
