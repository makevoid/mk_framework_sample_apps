# frozen_string_literal: true

module SampleApp30
  module Rivers
    def self.validate!(data, old = nil)
      Geometry.edge!(data)
      terrain = Geometry.terrain(data[:draft_id])
      raise MK::Conflict, 'A configured outlet cannot have an outgoing river.' if terrain.fetch(data[:from_cell_id])[:outlet]

      others = DB[:river_segments].where(draft_id: data[:draft_id]).exclude(id: old&.fetch(:id)).all
      raise MK::Conflict, 'A river hex has only one downstream segment.' if others.any? { |edge| edge[:from_cell_id] == data[:from_cell_id] }

      acyclic!(others + [data])
    end

    def self.acyclic!(edges)
      downstream = edges.to_h { |edge| [edge[:from_cell_id], edge[:to_cell_id]] }
      downstream.each_key do |start|
        seen = Set.new
        current = start
        while downstream[current]
          raise MK::Conflict, 'This river loops back on itself. Directed rivers cannot contain a cycle.' if seen.include?(current)

          seen.add(current)
          current = downstream[current]
        end
      end
    end

    def self.complete!(draft_id)
      edges = Catalog.rows(:river_segments, draft_id: draft_id)
      acyclic!(edges)
      terrain = Geometry.terrain(draft_id)
      outgoing = edges.map { |edge| edge[:from_cell_id] }
      edges.each do |edge|
        Geometry.edge!(edge)
        raise MK::Conflict, 'An outlet cannot have an outgoing river.' if terrain.fetch(edge[:from_cell_id])[:outlet]
        next if outgoing.include?(edge[:to_cell_id])
        next if terrain.fetch(edge[:to_cell_id])[:outlet]

        raise MK::Conflict, 'Every river must terminate at a configured water outlet before publication.'
      end
    end
  end
end
