# frozen_string_literal: true

module SampleApp22
  module Catalog
    MODELS = { editions: Edition, sections: Section, pitches: Pitch, stories: Story, revisions: Revision, claims: Claim, sources: Source, claim_sources: ClaimSource,
               findings: Finding, media_assets: MediaAsset, permissions: Permission, page_slots: PageSlot, snapshots: Snapshot,
               corrections: Correction, audit_events: AuditEvent }.freeze
    SCHEMAS = {
      editions: { name: String, theme: String, issue_number: Integer, page_count: Integer },
      sections: { name: String, description: String },
      pitches: { edition_id: Integer, section_id: Integer, title: String, angle: String, reporter: String },
      sources: { name: String, kind: String, reference: String, excerpt: String }
    }.freeze

    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record is already in use or has protected related history.'
    end

    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record"
    end

    def self.version!(record, input)
      raise MK::BadRequest, 'version is required' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before editing.' unless record[:version] == input[:version]
    end

    def self.attributes(request, table)
      Workflow.bounded(request.input.permit(**SCHEMAS.fetch(table)))
    end

    def self.index(request, table)
      page = request.page
      query = search(table, request.params['q'].to_s.strip[0, 120])
      { records: query.order(:id).limit(page[:limit], page[:offset]).all, total: query.count }
    end

    def self.search(table, text)
      query = DB[table]
      return query if text.empty?

      columns = MODELS.fetch(table).db_schema.select { |_key, spec| spec[:type] == :string }.keys
      terms = columns.map { |column| Sequel.ilike(column, "%#{query.escape_like(text)}%") }
      terms << Sequel.expr(id: text.to_i) if /\A\d+\z/.match?(text)
      terms.empty? ? query.where(Sequel.lit('1 = 0')) : query.where(Sequel.|(*terms))
    end

    def self.show(request, table)
      { record: find(table, request.path_params[:id]) }
    end

    def self.guard(table, record, values)
      edition_guard(record, values) if table == :editions && record
      pitch_guard(record, values) if table == :pitches
    end

    def self.edition_guard(record, values)
      raise MK::Conflict, 'Published issues are frozen.' unless record[:status] == 'planning'
      raise MK::Conflict, 'Page count is fixed when the issue is created.' if values.key?(:page_count) && values[:page_count] != record[:page_count]
    end

    def self.pitch_guard(record, values)
      raise MK::Conflict, 'A commissioned pitch is part of the reporting history.' if record && record[:status] != 'proposed'

      edition = find(:editions, values.fetch(:edition_id, record && record[:edition_id]))
      raise MK::Conflict, 'Choose an issue still in planning.' unless edition[:status] == 'planning'
    end

    def self.create(request, table)
      values = attributes(request, table)
      transaction do
        guard(table, nil, values)
        record = MODELS.fetch(table).create(values).values
        1.upto(record[:page_count]) { |page| PageSlot.create(edition_id: record[:id], page_number: page) } if table == :editions
        Workflow.audit("Added #{table.to_s.tr('_', ' ')}", record[:id])
        record
      end
    end

    def self.update(request, table)
      values = attributes(request, table)
      input = request.input.permit(version: Integer)
      transaction do
        record = find(table, request.path_params[:id])
        version!(record, input)
        guard(table, record, values)
        result = MODELS.fetch(table)[record[:id]].set(values.merge(version: record[:version] + 1)).save.values
        Workflow.audit("Edited #{table}", record[:id])
        result
      end
    end

    def self.delete(request, table)
      transaction do
        record = find(table, request.path_params[:id])
        guard(table, record, {})
        if table == :editions
          raise MK::Conflict, 'This issue has reporting history.' if DB[:pitches].where(edition_id: record[:id]).any?

          DB[:page_slots].where(edition_id: record[:id]).delete
        end
        MODELS.fetch(table)[record[:id]].destroy
        Workflow.audit("Deleted #{table}", record[:id])
        { deleted: true }
      end
    end
  end
end
