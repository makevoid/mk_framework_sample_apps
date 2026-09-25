# frozen_string_literal: true

require_relative 'model_registry'
require_relative 'catalog_reads'
module SampleApp27
  module Catalog
    SCHEMAS = {
      rounds: { name: String, description: String, budget_cents: Integer },
      project_proposals: { round_id: Integer, title: String, description: String, category: String, asset_key: String },
      cost_revisions: { project_id: Integer, amount_cents: Integer, notes: String },
      eligibility_decisions: { project_id: Integer, decision: String, reason: String }
    }.freeze
    ART = ['pocket-garden', 'reading-room', 'cycle-workshop', 'play-street', 'rain-garden', 'neighborhood'].freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record is protected by round history or already exists.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record."
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload the latest round before saving.' unless record[:version] == input[:version]
    end

    def self.bounded(input)
      input.each do |key, value|
        raise MK::BadRequest, "#{key} exceeds 20000 characters." if value.is_a?(String) && value.length > 20_000
      end
      input
    end

    def self.cents!(value)
      raise MK::BadRequest, 'Use whole cents from 1 to 100000000.' unless value.is_a?(Integer) && value.between?(1, 100_000_000)
    end

    def self.draft!(round)
      raise MK::Conflict, 'Voting has opened. Project costs, eligibility, budget and tie rules are frozen.' unless round[:status] == 'draft'
    end

    def self.round_for(table, record)
      case table
      when :rounds then record
      when :cost_revisions, :eligibility_decisions then round_for(:project_proposals, find(:project_proposals, record[:project_id]))
      when :allocation_entries then round_for(:count_runs, find(:count_runs, record[:count_id]))
      else find(:rounds, record[:round_id])
      end
    end

    def self.guard(table, input, old = nil)
      if table == :rounds
        cents!(input[:budget_cents])
        return
      end
      round = round_for(table, input)
      draft!(round)
      raise MK::Conflict, 'A project keeps its original round.' if old && input[:round_id] != old[:round_id]

      resource_values!(table, input)
    end

    def self.resource_values!(table, input)
      cents!(input[:amount_cents]) if table == :cost_revisions
      raise MK::BadRequest, 'Choose eligible or ineligible.' if table == :eligibility_decisions && !['eligible', 'ineligible'].include?(input[:decision])
      return unless table == :project_proposals && !ART.include?(input.fetch(:asset_key, 'pocket-garden'))

      raise MK::BadRequest, 'Choose a local project illustration.'
    end

    def self.touch_round(table, record)
      return if table == :rounds

      round = round_for(table, record)
      Round[round[:id]].update(version: round[:version] + 1)
    end

    def self.create(request, table)
      Auth.require_user!(request, 'facilitator')
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        guard(table, input)
        record = MODELS.fetch(table).create(input).values
        touch_round(table, record)
        record
      end
    end

    def self.update(request, table)
      Auth.require_user!(request, 'facilitator')
      input = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        draft!(round_for(table, old))
        guard(table, old.merge(input), old)
        record = MODELS.fetch(table)[old[:id]].update(input.merge(version: old[:version] + 1)).values
        touch_round(table, record)
        record
      end
    end

    def self.delete(request, table)
      Auth.require_user!(request, 'facilitator')
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        draft!(round_for(table, old))
        touch_round(table, old)
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end
  end
end
