# frozen_string_literal: true

module SampleApp29
  module Validation
    ART = ['leafy', 'roots', 'legumes', 'fruiting', 'herbs', 'flowers'].freeze
    PLANNING = [:seasons, :applications, :allocation_drafts, :plot_assignments, :planting_plans].freeze

    def self.guard(table, data, old = nil)
      Catalog.garden_for(table, data) unless table == :gardens
      immutable_parent!(data, old) if old
      planning_guard!(table, data, old)
      configuration!(table, data, old)
      seasonal!(table, data, old)
    end

    def self.planning_guard!(table, data, old)
      return unless PLANNING.include?(table)
      return if table == :seasons && !old

      Catalog.planning!(Catalog.season_for(table, data))
    end

    def self.enum!(value, allowed, message)
      raise MK::BadRequest, message unless allowed.include?(value)
    end

    def self.configuration!(table, data, old)
      case table
      when :gardens then garden!(data, old)
      when :bed_cells then enum!(data[:kind], ['bed', 'path'], 'Choose bed or path.')
      when :seasons then Catalog.integer!(data[:year], 2000, 2100, 'Season year')
      when :households then enum!(data[:color], ['sage', 'clay', 'lilac', 'ochre'], 'Choose sage, clay, lilac or ochre.')
      when :crop_families then enum!(data[:asset_key], ART, 'Choose a registered crop illustration.')
      when :rotation_rules then rotation!(data)
      end
    end

    def self.seasonal!(table, data, old)
      case table
      when :applications then application!(data)
      when :plot_assignments then Plots.validate!(data, old)
      when :planting_plans then Rotation.validate!(data)
      when :water_quotas then Water.quota!(data, old)
      end
    end

    def self.immutable_parent!(data, old)
      keys = [:garden_id, :season_id, :draft_id, :assignment_id, :household_id, :year, :week]
      raise MK::Conflict, 'This record keeps its original garden, season, household and parent.' if keys.any? { |key| old.key?(key) && old[key] != data[key] }
    end

    def self.garden!(data, old)
      Catalog.integer!(data[:width], 2, 8, 'Width')
      Catalog.integer!(data[:height], 2, 8, 'Height')
      raise MK::Conflict, 'Garden dimensions remain fixed after creation.' if old && old.values_at(:width, :height) != data.values_at(:width, :height)
    end

    def self.application!(data)
      season = Catalog.find(:seasons, data[:season_id])
      same_garden!(:households, data[:household_id], season[:garden_id])
      Catalog.integer!(data[:min_cells], 1, 64, 'Minimum requested cells')
      Catalog.integer!(data[:max_cells], data[:min_cells], 64, 'Maximum requested cells')
      return unless data[:preferred_household_id]

      same_garden!(:households, data[:preferred_household_id], season[:garden_id])
      raise MK::BadRequest, 'Choose another household as the preferred neighbor.' if data[:preferred_household_id] == data[:household_id]
    end

    def self.same_garden!(table, id, garden_id)
      raise MK::BadRequest, 'Choose a record from this garden.' unless Catalog.find(table, id)[:garden_id] == garden_id
    end

    def self.rotation!(data)
      same_garden!(:crop_families, data[:from_family_id], data[:garden_id])
      same_garden!(:crop_families, data[:to_family_id], data[:garden_id])
      raise MK::BadRequest, 'Choose block or warn.' unless ['block', 'warn'].include?(data[:severity])
    end

    def self.deletable!(table, old)
      Catalog.planning!(Catalog.season_for(table, old)) if PLANNING.include?(table)
      return unless table == :gardens

      dependencies = [:seasons, :households, :crop_families]
      raise MK::Conflict, 'A garden with seasonal records cannot be removed.' unless dependencies.all? { |t| DB[t].where(garden_id: old[:id]).empty? }

      DB[:bed_cells].where(garden_id: old[:id]).delete
    end
  end
end
