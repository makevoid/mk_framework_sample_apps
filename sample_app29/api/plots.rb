# frozen_string_literal: true

module SampleApp29
  module Plots
    def self.positive_id?(id) = id.is_a?(Integer) && id.positive?

    def self.ids(text)
      ids = JSON.parse(text.to_s)
      valid = ids.is_a?(Array) && ids.length.between?(1, 64) && ids.all? { |id| positive_id?(id) } && ids.uniq == ids
      raise MK::BadRequest, 'Choose 1–64 distinct garden-cell IDs.' unless valid

      ids
    rescue JSON::ParserError
      raise MK::BadRequest, 'Plot cells must be a JSON-array string.'
    end

    def self.cells_for(data)
      season = Catalog.season_for(:plot_assignments, data)
      ids = ids(data[:cells])
      cells = DB[:bed_cells].where(garden_id: season[:garden_id], id: ids).order(:id).all
      raise MK::BadRequest, 'A plot can contain only bed cells from its garden; paths stay shared.' unless cells.length == ids.length && cells.all? { |c| c[:kind] == 'bed' }
      raise MK::Conflict, 'A plot must be connected through shared edges, not just corners.' unless connected?(cells)

      cells
    end

    def self.connected?(cells)
      coordinates = cells.map { |c| [c[:x], c[:y]] }.to_set
      visited = Set.new
      queue = [coordinates.first]
      until queue.empty?
        point = queue.shift
        next if visited.include?(point)

        visited.add(point)
        x, y = point
        [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]].each { |neighbor| queue << neighbor if coordinates.include?(neighbor) && !visited.include?(neighbor) }
      end
      visited.length == cells.length
    end

    def self.validate!(data, old = nil, publishing: false)
      season = Catalog.season_for(:plot_assignments, data)
      application = DB[:applications][season_id: season[:id],
                                      household_id: data[:household_id]] or raise MK::Conflict,
                                                                                  'Record this household’s application before assigning a plot.'
      cells = cells_for(data)
      minimum = publishing ? application[:min_cells] : 1
      raise MK::Conflict, "This household needs #{minimum}–#{application[:max_cells]} cells in this allocation." unless cells.length.between?(minimum, application[:max_cells])

      no_overlap!(data, cells, old)
      cells
    end

    def self.no_overlap!(data, cells, old)
      others = DB[:plot_assignments].where(draft_id: data[:draft_id]).exclude(id: old&.fetch(:id)).all
      raise MK::Conflict, 'These cells overlap another household’s plot in this draft.' if others.any? { |other| (ids(other[:cells]) & cells.map { |c| c[:id] }).any? }
    end

    def self.neighbor_warnings(assignments, applications)
      assignments.filter_map do |assignment|
        application = applications.find { |a| a[:household_id] == assignment[:household_id] }
        preferred = application[:preferred_household_id]
        next unless preferred

        other = assignments.find { |a| a[:household_id] == preferred }
        next if other && adjacent?(cells_for(assignment), cells_for(other))

        { household_id: assignment[:household_id], preferred_household_id: preferred, reason: 'The preferred household is not allocated an edge-adjacent plot.' }
      end
    end

    def self.adjacent?(first, second)
      first.any? { |a| second.any? { |b| (a[:x] - b[:x]).abs + (a[:y] - b[:y]).abs == 1 } }
    end
  end
end
