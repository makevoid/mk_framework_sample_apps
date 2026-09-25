# frozen_string_literal: true

require_relative 'migration_phase'
module SampleApp28
  class Simulation
    include MigrationPhase
    attr_reader :state, :events

    def initialize(manifest, state, seed, number)
      @manifest = manifest
      @seed = seed
      @number = number
      @state = JSON.parse(JSON.generate(state))
      @events = []
      @cells, @species, @rules = manifest.values_at('cells', 'species', 'rules')
    end

    def roll(cell_id, species_id, phase)
      Digest::SHA256.hexdigest([@seed, @number, cell_id, species_id, phase].join(':'))[0, 12].to_i(16)
    end

    def portion(count, percent, cell_id, species_id, phase)
      whole, remainder = (count * percent).divmod(100)
      whole + (roll(cell_id, species_id, phase) % 100 < remainder ? 1 : 0)
    end

    def count(cell_id, species_id) = state.fetch(cell_id.to_s).fetch(species_id.to_s)

    def change(cell_id, species_id, delta, phase, explanation)
      return if delta.zero?

      state[cell_id.to_s][species_id.to_s] += delta
      events << { cell_id: cell_id, species_id: species_id, delta: delta, phase: phase, explanation: explanation }
    end

    def each_population
      @cells.each { |cell| @species.each { |species| yield cell, species, count(cell['id'], species['id']) } }
    end

    def advance(interventions)
      intervene(interventions)
      grow
      feed
      mortality_and_births
      migrate
      enforce_capacity
      { state: state, events: events }
    end

    def intervene(interventions)
      interventions.each do |intervention|
        if intervention[:kind] == 'population'
          cell, species = intervention.values_at(:cell_id, :species_id)
          change(cell, species, intervention[:value] - count(cell, species), 'intervention', intervention[:reason])
        else
          each_population do |cell, species, current|
            next unless species['kind'] == 'producer'

            retained = current * intervention[:value] / 100
            change(cell['id'], species['id'], retained - current, 'shortage', intervention[:reason])
          end
        end
      end
    end

    def grow
      each_population do |cell, species, current|
        next unless species['kind'] == 'producer'

        extra = portion(current, @rules['growth_pct'], cell['id'], species['id'], 'growth')
        space = [Scenario.capacity(cell, species, @rules) - current, 0].max
        change(cell['id'], species['id'], [extra, space].min, 'growth', 'Producer growth is limited by this habitat capacity; zero populations do not spontaneously return.')
      end
    end

    def feed
      @manifest['order'].each do |species_id|
        rule = @manifest['feeding'].find { |f| f['consumer_id'] == species_id }
        next unless rule

        @cells.each do |cell|
          current = count(cell['id'], species_id)
          available = count(cell['id'], rule['prey_id'])
          supported = [current, available / rule['demand']].min
          change(cell['id'], rule['prey_id'], -supported * rule['demand'], 'feeding', "Species ##{species_id} consumed #{rule['demand']} food units per supported individual.")
          change(cell['id'], species_id, supported - current, 'shortage', 'Individuals without their whole food demand die before reproduction.')
        end
      end
    end

    def mortality_and_births
      each_population do |cell, species, current|
        deaths = portion(current, @rules['mortality_pct'], cell['id'], species['id'], 'mortality')
        change(cell['id'], species['id'], -deaths, 'mortality', 'Natural mortality uses deterministic seeded integer rounding.')
        next unless species['kind'] == 'consumer'

        survivors = current - deaths
        births = portion(survivors, @rules['birth_pct'], cell['id'], species['id'], 'births')
        change(cell['id'], species['id'], births, 'births', 'Fed surviving consumers reproduce; newborns first feed in the next season.')
      end
    end

    def enforce_capacity
      each_population do |cell, species, current|
        excess = [current - Scenario.capacity(cell, species, @rules), 0].max
        change(cell['id'], species['id'], -excess, 'capacity', 'Population above the independent per-species habitat capacity is removed after migration.')
      end
    end
  end
end
