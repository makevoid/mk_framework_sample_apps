# frozen_string_literal: true

require_relative '../app'
module SampleApp28
  module Seeds
    def self.run
      Catalog.transaction do
        return unless World.empty?

        world = World.create(name: 'The little somewhere', description: 'A fictional island of luminous moss, seedhoppers and soft-footed predators.', width: 4, height: 4)
        species = species(world.id)
        cells(world.id, species)
        rules = RuleRevision.create(world_id: world.id, title: 'A generous season / R01', growth_pct: 45, birth_pct: 25, mortality_pct: 8, migration_pct: 12, capacity: 200)
        scenario = Scenario.freeze(world_id: world.id, version: 1, rule_revision_id: rules.id, title: 'Somewhere / first bottle')
        experiments(scenario[:id])
        RuleRevision.create(world_id: world.id, title: 'Slower renewal / R02', growth_pct: 25, birth_pct: 15, mortality_pct: 8, migration_pct: 12, capacity: 200)
      end
    end

    def self.species(world_id)
      definitions = [
        ['Glowmoss', 'producer', ['meadow', 'woodland', 'wetland'], 'glowmoss', 'A fictional luminous groundcover. Food units represent the toy model, not real biomass.'],
        ['Seedhopper', 'consumer', ['meadow', 'woodland'], 'seedhopper', 'A curious little grazer that consumes glowmoss in whole units.'],
        ['Velvetfox', 'consumer', ['meadow', 'woodland'], 'velvetfox', 'A soft-footed fictional predator whose food rule follows seedhoppers.'],
        ['Poolskimmer', 'consumer', ['wetland'], 'poolskimmer', 'A pond-dwelling grazer that shares the producer food source.']
      ]
      species = definitions.map do |name, kind, habitats, asset, description|
        Species.create(world_id: world_id, name: name, kind: kind, habitats: habitats.to_json, asset_key: asset, description: description)
      end
      [[1, 0, 2], [2, 1, 1], [3, 0, 2]].each do |consumer, prey, demand|
        FeedingRule.create(world_id: world_id, consumer_id: species[consumer].id, prey_id: species[prey].id, demand: demand)
      end
      species
    end

    def self.cells(world_id, species)
      habitats = ['woodland', 'woodland', 'meadow', 'stone', 'woodland', 'meadow', 'meadow', 'wetland', 'meadow', 'meadow', 'wetland', 'wetland', 'stone', 'meadow', 'wetland',
                  'stone']
      habitats.each_with_index do |habitat, i|
        amounts = if habitat == 'stone'
                    [0, 0, 0, 0]
                  else
                    habitat == 'wetland' ? [90, 0, 0, 8] : [110, 14, 3, 0]
                  end
        HabitatCell.create(world_id: world_id, x: i % 4, y: i / 4, habitat: habitat, populations: species.map.with_index { |s, index| [s.id.to_s, amounts[index]] }.to_h.to_json)
      end
    end

    def self.experiments(scenario_id)
      control = RunFlow.start(scenario_id: scenario_id, title: 'The undisturbed island', seed: 280_054)
      repeat = RunFlow.start(scenario_id: scenario_id, title: 'Same seed / same starting point', seed: 280_054)
      [control, repeat].each { |run| 4.times { advance(run[:id]) } }
      parent = Run[control[:id]]
      branch = RunFlow.branch(id: parent.id, version: parent.version, turn_number: 2, title: 'A sudden shortage')
      RunFlow.intervene(id: branch[:id], version: 1, kind: 'shortage', value: 15, reason: 'A fictional dry-season event leaves 15% of producer food before growth.')
      2.times { advance(branch[:id]) }
    end

    def self.advance(id)
      run = Run[id]
      RunFlow.advance(id: id, version: run.version, turn_number: run.current_turn)
    end
  end
end
