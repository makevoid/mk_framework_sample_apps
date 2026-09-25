# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp33
  module Catalog
    SCHEMAS = {
      neighborhoods: { name: String, description: String },
      scenario_revisions: { neighborhood_id: Integer, title: String, description: String },
      generators: { revision_id: Integer, key: String, name: String, kind: String },
      supply_profiles: { generator_id: Integer, units: String },
      loads: { revision_id: Integer, key: String, name: String, kind: String, priority: Integer, units: [String, NilClass], description: String },
      task_windows: { load_id: Integer, earliest: Integer, latest: Integer, scheduled_start: Integer, energy_units: Integer },
      battery_definitions: { revision_id: Integer, name: String, capacity: Integer, initial_units: Integer, charge_limit: Integer,
                             discharge_limit: Integer, charge_efficiency: Integer, discharge_efficiency: Integer },
      dispatch_policies: { revision_id: Integer, minimum_reserve: Integer, notes: String },
      battery_schedules: { revision_id: Integer, interval: Integer, mode: String, units: Integer }
    }.freeze
    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected dependencies or already exists.'
    end

    def self.find(table, id) = DB[table][id: id] || raise(MK::NotFound, "Missing #{table} record.")
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before saving.' unless input[:version] == record[:version]
    end

    def self.integer!(value, low, high, label)
      raise MK::BadRequest, "#{label} must be a whole number from #{low} to #{high}." unless value.is_a?(Integer) && value.between?(low, high)
    end

    def self.bounded(input)
      raise MK::BadRequest, 'Text is limited to 20000 characters.' if input.values.any? { |v| v.is_a?(String) && v.length > 20_000 }

      input
    end

    def self.revision_id(table, record)
      return record[:id] if table == :scenario_revisions
      return record[:revision_id] if record[:revision_id]
      return find(:generators, record[:generator_id])[:revision_id] if table == :supply_profiles
      return find(:loads, record[:load_id])[:revision_id] if table == :task_windows

      nil
    end

    def self.touch(table, record)
      id = revision_id(table, record)
      return unless id

      revision = ScenarioRevision[id]
      revision.update(version: revision.version + 1)
    end

    def self.create(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      defaults(table, input)
      transaction do
        Validation.guard(table, input)
        record = MODELS.fetch(table).create(input).values
        touch(table, record) unless table == :scenario_revisions
        record
      end
    end

    def self.defaults(table, input)
      input[:description] ||= '' if SCHEMAS[table].key?(:description)
      input[:notes] ||= '' if table == :dispatch_policies
      input[:priority] ||= 50 if table == :loads
    end

    def self.update(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        data = old.merge(input)
        Validation.guard(table, data, old)
        record = MODELS.fetch(table)[old[:id]].update(data.slice(*SCHEMAS.fetch(table).keys).merge(version: old[:version] + 1)).values
        touch(table, record) unless table == :scenario_revisions
        record
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        touch(table, old) unless [:neighborhoods, :scenario_revisions].include?(table)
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
