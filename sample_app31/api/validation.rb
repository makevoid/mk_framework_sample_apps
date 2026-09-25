# frozen_string_literal: true

module SampleApp31
  module Validation
    def self.guard(table, input, old = nil)
      identity!(table, input, old)

      case table
      when :scenario_revisions then Catalog.find(:networks, input[:network_id])
      when :water_nodes then node!(input, old)
      when :channels then channel!(input, old)
      when :reservoirs then reservoir!(input)
      when :demand_profiles then demand!(input)
      when :allocation_rules
        Catalog.find(:channels, input[:channel_id])
        Catalog.integer!(input[:priority], 1, 100, 'Allocation priority')
      end
    end

    def self.identity!(table, input, old)
      return unless old

      fixed = [:network_id, :revision_id, :node_id, :channel_id]
      fixed += [:key, :kind] if table == :water_nodes
      raise MK::Conflict, 'Parent relationships and node identities are fixed.' if fixed.any? { |k| input[k] != old[k] }
    end

    def self.node!(input, old)
      Catalog.find(:scenario_revisions, input[:revision_id])
      unless input[:key].is_a?(String) && input[:key].match?(/\A[a-z][a-z0-9_-]{0,31}\z/)
        raise MK::BadRequest,
              'Node key uses 1–32 lowercase letters, digits, underscores or hyphens, starting with a letter.'
      end
      raise MK::BadRequest, 'Choose source, reservoir, junction or consumer.' unless ['source', 'reservoir', 'junction', 'consumer'].include?(input[:kind])

      Catalog.integer!(input[:x], 5, 95, 'Horizontal position')
      Catalog.integer!(input[:y], 5, 95, 'Vertical position')
      raise MK::Conflict, 'A scenario supports at most 24 nodes.' if !old && DB[:water_nodes].where(revision_id: input[:revision_id]).count >= 24
    end

    def self.channel!(input, old)
      Catalog.find(:scenario_revisions, input[:revision_id])
      Catalog.integer!(input[:capacity], 1, 1_000_000, 'Channel capacity')
      Catalog.integer!(input[:loss_pct], 0, 100, 'Channel loss percent')
      Topology.channel!(input, old)
    end

    def self.reservoir!(input)
      node = Catalog.find(:water_nodes, input[:node_id])
      raise MK::Conflict, 'Storage belongs to a reservoir node.' unless node[:kind] == 'reservoir'

      Catalog.integer!(input[:capacity], 1, 1_000_000, 'Storage capacity')
      Catalog.integer!(input[:initial_units], 0, input[:capacity], 'Initial storage')
    end

    def self.demand!(input)
      node = Catalog.find(:water_nodes, input[:node_id])
      raise MK::Conflict, 'Demand belongs to a consumer node.' unless node[:kind] == 'consumer'

      Catalog.integer!(input[:units], 0, 1_000_000, 'Demand per turn')
    end
  end
end
