# frozen_string_literal: true

require_relative '../app'
module SampleApp33
  module Seeds
    SOLAR = [0, 0, 0, 0, 0, 0, 1, 3, 7, 12, 16, 18, 18, 16, 12, 7, 3, 1, 0, 0, 0, 0, 0, 0].freeze
    HOMES = [1, 1, 1, 1, 1, 1, 2, 3, 3, 3, 3, 3, 3, 3, 3, 3, 4, 5, 6, 6, 5, 4, 2, 1].freeze
    def self.run
      return unless Neighborhood.empty?

      Catalog.transaction do
        neighborhood = Neighborhood.create(name: 'Sunward neighborhood',
                                           description: 'A fictional neighborhood, manually entered profiles and a shared battery. Abstract energy units only.')
        revision = ScenarioRevision.create(neighborhood_id: neighborhood.id, title: 'The evening squeeze',
                                           description: 'A flexible studio task waits until evening, after the sunny hours.')
        create_generators(revision.id)
        create_loads(revision.id)
        create_battery(revision.id)
        run = Scenario.start(id: revision.id, version: revision.version, title: 'Baseline / the evening squeeze')
        RunFlow.resolve_day(id: run[:id], version: run[:version])
      end
    end

    def self.create_generators(revision_id)
      solar = Generator.create(revision_id: revision_id, key: 'rooftops', name: 'The sun roofs', kind: 'solar')
      SupplyProfile.create(generator_id: solar.id, units: JSON.generate(SOLAR))
      wind = Generator.create(revision_id: revision_id, key: 'breeze', name: 'The little wind field', kind: 'wind')
      SupplyProfile.create(generator_id: wind.id, units: JSON.generate(Array.new(24, 1)))
    end

    def self.create_loads(revision_id)
      Load.create(revision_id: revision_id, key: 'homes', name: 'The neighborhood homes', kind: 'fixed', priority: 10, units: JSON.generate(HOMES),
                  description: 'A fictional daily household-demand profile with an evening peak.')
      task = Load.create(revision_id: revision_id, key: 'studio', name: 'The shared studio', kind: 'flexible', priority: 50, units: nil,
                         description: 'Twelve abstract energy units of flexible work, which can progress over several eligible hours.')
      TaskWindow.create(load_id: task.id, earliest: 9, latest: 21, scheduled_start: 19, energy_units: 12)
    end

    def self.create_battery(revision_id)
      BatteryDefinition.create(revision_id: revision_id, name: 'The neighborhood battery', capacity: 16, initial_units: 4, charge_limit: 8, discharge_limit: 6,
                               charge_efficiency: 80, discharge_efficiency: 80)
      DispatchPolicy.create(revision_id: revision_id, minimum_reserve: 0,
                            notes: 'Serve loads by ascending priority, stable-key ties. Charge from surplus; withdraw only for a shortfall.')
    end
  end
end
