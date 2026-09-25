# frozen_string_literal: true

module SampleApp28
  module MigrationPhase
    def neighbors(cell, species)
      adjacent = @cells.select do |other|
        (other['x'] - cell['x']).abs + (other['y'] - cell['y']).abs == 1 && Scenario.capacity(other, species, @rules).positive?
      end
      adjacent.sort_by { |other| other['id'] }
    end

    def migrate
      moves = []
      each_population do |cell, species, current|
        choices = neighbors(cell, species)
        next if choices.empty?

        amount = portion(current, @rules['migration_pct'], cell['id'], species['id'], 'migration')
        destination = choices[roll(cell['id'], species['id'], 'destination') % choices.length]
        moves << [cell['id'], destination['id'], species['id'], amount]
      end
      moves.each do |from, to, species, amount|
        change(from, species, -amount, 'migration', "Moved to orthogonal neighbor cell ##{to} using a seeded choice.")
        change(to, species, amount, 'migration', "Arrived from cell ##{from}; all moves use the same pre-migration state.")
      end
    end
  end
end
