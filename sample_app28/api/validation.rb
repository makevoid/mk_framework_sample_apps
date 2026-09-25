# frozen_string_literal: true

module SampleApp28
  module Validation
    def self.guard(table, data, old = nil)
      return world!(data, old) if table == :worlds

      Catalog.find(:worlds, data[:world_id])
      same_world!(data, old)

      case table
      when :habitat_cells then cell!(data)
      when :species then species!(data, old)
      when :feeding_rules then feeding!(data, old)
      when :rule_revisions then rules!(data)
      end
    end

    def self.same_world!(data, old)
      raise MK::Conflict, 'Records keep their original world.' if old && old[:world_id] != data[:world_id]
    end

    def self.world!(data, old)
      Catalog.integer!(data[:width], 2, 6, 'Width')
      Catalog.integer!(data[:height], 2, 6, 'Height')
      raise MK::Conflict, 'World dimensions are fixed after creation.' if old && old.values_at(:width, :height) != data.values_at(:width, :height)
    end

    def self.cell!(data)
      raise MK::BadRequest, 'Choose meadow, woodland, wetland or stone.' unless Catalog::HABITATS.include?(data[:habitat])

      Catalog.populations!(data[:populations], data[:world_id])
    end

    def self.species!(data, old)
      raise MK::BadRequest, 'Choose producer or consumer.' unless ['producer', 'consumer'].include?(data[:kind])
      raise MK::Conflict, 'A species keeps its original food-chain role.' if old && old[:kind] != data[:kind]

      habitats!(data[:habitats])
      raise MK::BadRequest, 'Choose a registered local species illustration.' unless Catalog::ART.include?(data[:asset_key])
      raise MK::Conflict, 'A miniature world supports at most six species.' if !old && DB[:species].where(world_id: data[:world_id]).count >= 6
    end

    def self.habitats!(text)
      habitats = Catalog.parse(text)
      valid = habitats.is_a?(Array) && !habitats.empty? && habitats.uniq == habitats && (habitats - Catalog::HABITATS).empty?
      raise MK::BadRequest, 'Choose distinct suitable habitats.' unless valid
    end

    def self.feeding!(data, old)
      consumer = Catalog.find(:species, data[:consumer_id])
      prey = Catalog.find(:species, data[:prey_id])
      valid = consumer[:kind] == 'consumer' && [consumer[:world_id], prey[:world_id]].all? { |id| id == data[:world_id] } && consumer[:id] != prey[:id]
      raise MK::BadRequest, 'Use a consumer and a different food species in the same world.' unless valid

      Catalog.integer!(data[:demand], 1, 10, 'Food demand')
      rows = DB[:feeding_rules].where(world_id: data[:world_id]).exclude(id: old&.fetch(:id)).all
      Scenario.order(DB[:species].where(world_id: data[:world_id]).all, rows + [data], complete: false)
    end

    def self.rules!(data)
      [:growth_pct, :birth_pct, :mortality_pct, :migration_pct].each { |key| Catalog.integer!(data[key], 0, 100, key.to_s) }
      Catalog.integer!(data[:capacity], 10, 10_000, 'Per-species meadow capacity')
    end
  end
end
