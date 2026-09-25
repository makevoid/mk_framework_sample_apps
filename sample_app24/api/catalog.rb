# frozen_string_literal: true

require 'json'
require 'digest'
module SampleApp24
  module Catalog
    MODELS = { sites: Site, trenches: Trench, contexts: Context, context_revisions: ContextRevision,
               links: Link, equivalence_proposals: EquivalenceProposal, finds: Find, find_locations: FindLocation,
               photographs: Photograph, interpretations: Interpretation, review_decisions: ReviewDecision,
               archive_snapshots: ArchiveSnapshot }.freeze
    SCHEMAS = {
      sites: { name: String, description: String },
      trenches: { site_id: Integer, name: String, x: Numeric, y: Numeric, width: Numeric, height: Numeric },
      contexts: { trench_id: Integer, name: String, kind: String, description: String, dating: String }
    }.freeze
    ASSETS = ['excavation-aerial', 'section-wall', 'ceramic-fragment', 'bronze-pin', 'field-lab'].freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has related history or the relationship already exists.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record."
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required.' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before editing; your notes have been kept.' unless record[:version] == input[:version]
    end

    def self.bounded(input)
      input.each do |key, value|
        raise MK::BadRequest, "#{key} is too long (maximum 12000 characters)." if value.is_a?(String) && value.length > 12_000
        raise MK::BadRequest, "#{key} must be finite." if value.is_a?(Numeric) && !value.finite?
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

    def self.context_site(id)
      context = find(:contexts, id)
      find(:trenches, context[:trench_id])[:site_id]
    end

    def self.revision(record, reason)
      ContextRevision.create(record.slice(:name, :kind, :description, :dating).merge(context_id: record[:id], number: record[:version], reason: reason))
    end

    def self.create(request, table)
      values = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      transaction do
        Geometry.guard(table, values)
        record = MODELS.fetch(table).create(values).values
        revision(record, 'Initial field observation') if table == :contexts
        record
      end
    end

    def self.update(request, table)
      values = bounded(request.input.permit(**SCHEMAS.fetch(table)))
      input = bounded(request.input.permit(version: Integer, reason: String))
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, input)
        Geometry.guard(table, old.merge(values), old)
        raise MK::BadRequest, 'Explain why this observation is being revised.' if table == :contexts && input[:reason].to_s.strip.empty?

        record = change(table, old, values)
        revision(record, input[:reason]) if table == :contexts
        record
      end
    end

    def self.change(table, old, values)
      MODELS.fetch(table)[old[:id]].set(values.merge(version: old[:version] + 1)).save.values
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
