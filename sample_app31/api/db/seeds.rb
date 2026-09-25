# frozen_string_literal: true

require_relative '../app'
module SampleApp31
  module Seeds
    def self.run
      return unless Network.empty?

      Catalog.transaction do
        network = Network.create(name: 'The Saffron Valley', description: 'An invented canal town, learning to share a small source through dry turns.')
        revision = ScenarioRevision.create(network_id: network.id, title: 'The narrow eastern canal',
                                           description: 'Two neighborhoods share a reservoir. The eastern branch carries only two units per turn.')
        nodes = create_nodes(revision.id)
        create_channels(revision.id, nodes)
        Reservoir.create(node_id: nodes[:cistern].id, capacity: 40, initial_units: 12)
        DemandProfile.create(node_id: nodes[:orchard].id, units: 6)
        DemandProfile.create(node_id: nodes[:terrace].id, units: 6)
        run_demo(revision)
      end
    end

    def self.run_demo(revision)
      run = Scenario.start(id: revision.id, version: revision.version, title: 'Dry season / narrow canal')
      3.times do
        current = SimulationRun[run[:id]].values
        RunFlow.advance(id: current[:id], version: current[:version], inputs: '{"spring":10}')
      end
      current = SimulationRun[run[:id]].values
      RunFlow.finish(id: current[:id], version: current[:version])
    end

    def self.create_nodes(revision_id)
      [[:spring, 'Cloudbreak spring', 'source', 15, 48], [:cistern, 'The blue cistern', 'reservoir', 43, 48],
       [:orchard, 'Orchard quarter', 'consumer', 79, 23], [:terrace, 'Terrace quarter', 'consumer', 79, 76]].to_h do |key, name, kind, x, y|
        [key, WaterNode.create(revision_id: revision_id, key: key.to_s, name: name, kind: kind, x: x, y: y, description: '')]
      end
    end

    def self.create_channels(revision_id, nodes)
      [[:spring, :cistern, 'The high aqueduct', 20, 10, 10], [:cistern, :orchard, 'Orchard channel', 6, 0, 10],
       [:cistern, :terrace, 'The narrow east', 2, 0, 20]].each do |row|
        from, to, name, capacity, loss, priority = row
        channel = Channel.create(revision_id: revision_id, from_node_id: nodes[from].id, to_node_id: nodes[to].id, name: name, capacity: capacity, loss_pct: loss)
        AllocationRule.create(channel_id: channel.id, priority: priority)
      end
    end
  end
end
