# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp31
  module Catalog
    SCHEMAS = {
      networks: { name: String, description: String },
      scenario_revisions: { network_id: Integer, title: String, description: String },
      water_nodes: { revision_id: Integer, key: String, name: String, kind: String, x: Integer, y: Integer, description: String },
      channels: { revision_id: Integer, from_node_id: Integer, to_node_id: Integer, name: String, capacity: Integer, loss_pct: Integer },
      reservoirs: { node_id: Integer, capacity: Integer, initial_units: Integer },
      demand_profiles: { node_id: Integer, units: Integer },
      allocation_rules: { channel_id: Integer, priority: Integer }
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
      return record[:revision_id] if [:water_nodes, :channels].include?(table)
      return find(:water_nodes, record[:node_id])[:revision_id] if [:reservoirs, :demand_profiles].include?(table)
      return find(:channels, record[:channel_id])[:revision_id] if table == :allocation_rules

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
      input[:description] ||= '' if SCHEMAS[table].key?(:description)
      input[:loss_pct] ||= 0 if table == :channels
      transaction do
        Validation.guard(table, input)
        record = MODELS.fetch(table).create(input).values
        touch(table, record) unless table == :scenario_revisions
        record
      end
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
        touch(table, old) unless [:networks, :scenario_revisions].include?(table)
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
