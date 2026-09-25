# frozen_string_literal: true

require_relative 'model_registry'
require_relative 'catalog_schema'
module SampleApp25
  module Catalog
    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected research history or the entry already exists.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record."
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload the current research before saving.' unless input[:version] == record[:version]
    end

    def self.bounded(input)
      input.each do |key, value|
        raise MK::BadRequest, "#{key} exceeds 12000 characters." if value.is_a?(String) && value.length > 12_000
      end
      input
    end

    def self.index(request, table)
      page = request.page
      query = DB[table]
      { records: query.order(:id).limit(page[:limit], page[:offset]).all, total: query.count }
    end

    def self.show(request, table)
      { record: find(table, request.path_params[:id]) }
    end

    def self.range!(values, first, last)
      low, high = values.values_at(first, last)
      valid = [low, high].compact.all? { |year| year.between?(1000, 2100) }
      valid &&= low.nil? || high.nil? || low <= high
      raise MK::BadRequest, 'Date bounds must be ordered years between 1000 and 2100; leave unknown bounds blank.' unless valid
    end

    def self.person_dates!(values)
      range!(values, :birth_earliest, :birth_latest)
      range!(values, :death_earliest, :death_latest)
      return unless values[:birth_earliest] && values[:death_latest] && values[:birth_earliest] > values[:death_latest]

      raise MK::BadRequest, 'The recorded birth cannot be entirely after the recorded death.'
    end

    def self.ownership!(table, values, old)
      if values[:tree_id]
        find(:research_trees, values[:tree_id])
        raise MK::Conflict, 'Research records keep their original tree.' if old && values[:tree_id] != old[:tree_id]
      end
      return unless table == :excerpts

      find(:sources, values[:source_id])
      raise MK::Conflict, 'An excerpt keeps its original source.' if old && old[:source_id] != values[:source_id]
    end

    def self.guard(table, values, old = nil)
      ownership!(table, values, old)
      case table
      when :people
        person_dates!(values)
        raise MK::BadRequest, 'Choose a local portrait.' unless PORTRAITS.include?(values.fetch(:portrait, 'mira-portrait'))
      when :events then range!(values, :earliest, :latest)
      when :sources
        raise MK::BadRequest, 'Choose a local archive plate.' unless PLATES.include?(values.fetch(:asset_key, 'archive-table'))
      end
    end

    def self.create(request, table)
      values = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        guard(table, values)
        MODELS.fetch(table).create(values).values
      end
    end

    def self.update(request, table)
      values = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        guard(table, old.merge(values), old)
        record = MODELS.fetch(table)[old[:id]].update(values.merge(version: old[:version] + 1)).values
        Identity.touch(affected(table, record))
        record
      end
    end

    def self.affected(table, record)
      case table
      when :people then [record[:id]]
      when :events then DB[:participations].where(event_id: record[:id]).select_map(:person_id)
      when :sources then Evidence.people_for_excerpts(DB[:excerpts].where(source_id: record[:id]).select_map(:id))
      when :excerpts then Evidence.people_for_excerpts([record[:id]])
      else []
      end
    end

    def self.delete(request, table)
      transaction do
        record = find(table, request.path_params[:id])
        version!(record, request.input.permit(version: Integer))
        MODELS.fetch(table)[record[:id]].destroy
        { deleted: true }
      end
    end
  end
end
