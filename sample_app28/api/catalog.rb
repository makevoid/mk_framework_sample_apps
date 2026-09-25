# frozen_string_literal: true

require_relative 'model_registry'
require_relative 'validation'
module SampleApp28
  module Catalog
    HABITATS = ['meadow', 'woodland', 'wetland', 'stone'].freeze
    ART = ['glowmoss', 'seedhopper', 'velvetfox', 'poolskimmer', 'island', 'terrarium'].freeze
    SCHEMAS = {
      worlds: { name: String, description: String, width: Integer, height: Integer },
      habitat_cells: { habitat: String, populations: String },
      species: { world_id: Integer, name: String, description: String, kind: String, habitats: String, asset_key: String },
      feeding_rules: { world_id: Integer, consumer_id: Integer, prey_id: Integer, demand: Integer },
      rule_revisions: { world_id: Integer, title: String, growth_pct: Integer, birth_pct: Integer, mortality_pct: Integer, migration_pct: Integer, capacity: Integer }
    }.freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record is protected by ecosystem history or already exists.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record."
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before saving or advancing.' unless input[:version] == record[:version]
    end

    def self.bounded(input)
      raise MK::BadRequest, 'Text is limited to 20000 characters.' if input.values.any? { |v| v.is_a?(String) && v.length > 20_000 }

      input
    end

    def self.integer!(value, low, high, label)
      raise MK::BadRequest, "#{label} must be a whole number from #{low} to #{high}." unless value.is_a?(Integer) && value.between?(low, high)
    end

    def self.parse(text)
      JSON.parse(text.to_s)
    rescue JSON::ParserError
      raise MK::BadRequest, 'Use valid JSON for the structured field.'
    end

    def self.population_entry?(key, value)
      key.match?(/\A[1-9]\d*\z/) && value.is_a?(Integer) && value.between?(0, 10_000)
    end

    def self.populations!(text, world_id)
      data = parse(text)
      valid = data.is_a?(Hash) && data.all? { |key, value| population_entry?(key, value) }
      raise MK::BadRequest, 'Population entries require species IDs and nonnegative whole counts up to 10000.' unless valid

      ids = DB[:species].where(world_id: world_id).select_map(:id)
      raise MK::BadRequest, 'Populations must belong to this world.' unless (data.keys.map(&:to_i) - ids).empty?

      data
    end

    def self.create(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        Validation.guard(table, input)
        record = MODELS.fetch(table).create(input).values
        record[:height].times { |y| record[:width].times { |x| HabitatCell.create(world_id: record[:id], x: x, y: y) } } if table == :worlds
        touch_world(table, record)
        record
      end
    end

    def self.update(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        Validation.guard(table, old.merge(input), old)
        record = MODELS.fetch(table)[old[:id]].update(input.merge(version: old[:version] + 1)).values
        touch_world(table, record)
        record
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        deletable!(table, old)
        touch_world(table, old)
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end

    def self.deletable!(table, old)
      if table == :worlds
        unless [:species, :rule_revisions, :scenario_snapshots].all? { |t| DB[t].where(world_id: old[:id]).empty? }
          raise MK::Conflict, 'A world with research records cannot be removed.'
        end

        DB[:habitat_cells].where(world_id: old[:id]).delete
      elsif table == :species
        used = DB[:habitat_cells].where(world_id: old[:world_id]).any? { |cell| JSON.parse(cell[:populations]).fetch(old[:id].to_s, 0).positive? }
        raise MK::Conflict, 'Remove initial populations before deleting this species.' if used
      end
    end

    def self.touch_world(table, record)
      return if table == :worlds

      world = World[record[:world_id]]
      world.update(version: world.version + 1)
    end

    def self.index(request, table)
      page = request.page
      { records: DB[table].order(:id).limit(page[:limit], page[:offset]).all, total: DB[table].count }
    end

    def self.show(request, table) = { record: find(table, request.path_params[:id]) }
  end
end
