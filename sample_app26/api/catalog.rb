# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp26
  module Catalog
    SCHEMAS = {
      games: { name: String, description: String },
      component_definitions: { game_id: Integer, name: String, kind: String },
      ruleset_revisions: { game_id: Integer, title: String, text: String, scoring_label: String, score_min: Integer, score_max: Integer },
      component_revisions: { definition_id: Integer, title: String, text: String, asset_key: String },
      scenarios: { game_id: Integer, title: String, description: String, seat_count: Integer, requirements: String },
      test_questions: { game_id: Integer, prompt: String, required: [TrueClass, FalseClass] }
    }.freeze
    ART = ['mosskeeper', 'lantern-fox', 'moon-moth', 'river-spirit', 'tabletop', 'prototype-box'].freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected test history or already exists. Use an amendment for corrections.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record."
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before saving; your draft has been retained.' unless input[:version] == record[:version]
    end

    def self.bounded(input)
      input.each do |key, value|
        raise MK::BadRequest, "#{key} exceeds 20000 characters." if value.is_a?(String) && value.length > 20_000
      end
      input
    end

    def self.array(text)
      result = JSON.parse(text.to_s)
      raise MK::BadRequest, 'Provide a JSON array with at most 100 entries.' unless result.is_a?(Array) && result.length <= 100

      result
    rescue JSON::ParserError
      raise MK::BadRequest, 'The component list must be a valid JSON array.'
    end

    def self.guard(table, values, old = nil)
      if values[:game_id]
        find(:games, values[:game_id])
        raise MK::Conflict, 'Records retain their original game.' if old && old[:game_id] != values[:game_id]
      end
      case table
      when :ruleset_revisions then Manifest.scoring!(values)
      when :component_revisions then Manifest.component!(values)
      when :scenarios then Manifest.scenario!(values)
      end
    end

    def self.index(request, table)
      page = request.page
      { records: DB[table].order(:id).limit(page[:limit], page[:offset]).all, total: DB[table].count }
    end

    def self.show(request, table) = { record: find(table, request.path_params[:id]) }

    def self.create(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        guard(table, input)
        MODELS.fetch(table).create(input).values
      end
    end

    def self.update(request, table)
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        guard(table, old.merge(input), old)
        MODELS.fetch(table)[old[:id]].update(input.merge(version: old[:version] + 1)).values
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        Manifest.deletable!(table, old[:id])
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end
  end
end
