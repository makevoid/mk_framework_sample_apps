# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp29
  module Catalog
    SCHEMAS = {
      gardens: { name: String, description: String, width: Integer, height: Integer },
      bed_cells: { kind: String },
      seasons: { garden_id: Integer, year: Integer, name: String },
      households: { garden_id: Integer, name: String, description: String, color: String },
      applications: { season_id: Integer, household_id: Integer, min_cells: Integer, max_cells: Integer, preferred_household_id: [Integer, NilClass], notes: String },
      allocation_drafts: { season_id: Integer, name: String, explanation: String },
      plot_assignments: { draft_id: Integer, household_id: Integer, title: String, cells: String },
      crop_families: { garden_id: Integer, name: String, asset_key: String, notes: String },
      rotation_rules: { garden_id: Integer, from_family_id: Integer, to_family_id: Integer, severity: String, reason: String },
      planting_plans: { assignment_id: Integer, family_id: Integer, notes: String, warning_ack: String },
      water_quotas: { season_id: Integer, week: Integer, budget_liters: Integer }
    }.freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected dependencies or already exists.'
    end

    def self.find(table, id) = DB[table][id: id] || raise(MK::NotFound, "Missing #{table} record.")

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload the garden before saving.' unless input[:version] == record[:version]
    end

    def self.integer!(value, low, high, label)
      raise MK::BadRequest, "#{label} must be a whole number from #{low} to #{high}." unless value.is_a?(Integer) && value.between?(low, high)
    end

    def self.bounded(input)
      raise MK::BadRequest, 'Text is limited to 20000 characters.' if input.values.any? { |v| v.is_a?(String) && v.length > 20_000 }

      input
    end

    def self.season_for(table, record)
      case table
      when :seasons then record
      when :plot_assignments then season_for(:allocation_drafts, find(:allocation_drafts, record[:draft_id]))
      when :planting_plans then season_for(:plot_assignments, find(:plot_assignments, record[:assignment_id]))
      else find(:seasons, record[:season_id])
      end
    end

    def self.garden_for(table, record)
      return record if table == :gardens
      return find(:gardens, record[:garden_id]) if record.key?(:garden_id)

      find(:gardens, season_for(table, record)[:garden_id])
    end

    def self.planning!(season)
      raise MK::Conflict, 'This season is published. Its applications, plots and planting plans are preserved.' unless season[:status] == 'planning'
    end

    def self.touch(table, record)
      unless table == :gardens
        garden = garden_for(table, record)
        Garden[garden[:id]].update(version: garden[:version] + 1)
      end
      draft = if table == :plot_assignments
                record[:draft_id]
              else
                table == :planting_plans ? find(:plot_assignments, record[:assignment_id])[:draft_id] : nil
              end
      AllocationDraft[draft].update(version: AllocationDraft[draft].version + 1) if draft
    end

    def self.create(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        Validation.guard(table, input)
        record = MODELS.fetch(table).create(input).values
        record[:height].times { |y| record[:width].times { |x| BedCell.create(garden_id: record[:id], x: x, y: y) } } if table == :gardens
        touch(table, record)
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
        touch(table, record)
        record
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        Validation.deletable!(table, old)
        touch(table, old)
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end

    def self.index(request, table)
      page = request.page
      { records: DB[table].order(:id).limit(page[:limit], page[:offset]).all, total: DB[table].count }
    end

    def self.show(request, table) = { record: find(table, request.path_params[:id]) }
  end
end
