# frozen_string_literal: true

require_relative 'model_registry'
module SampleApp32
  module Catalog
    SCHEMAS = {
      projects: { name: String, description: String },
      sites: { project_id: Integer, name: String, habitat: String, x: Integer, y: Integer, description: String },
      route_definitions: { project_id: Integer, name: String, site_ids: String, description: String },
      survey_protocols: { project_id: Integer, name: String, survey_method: String, target_group: String, description: String },
      visits: { project_id: Integer, kind: String, protocol_id: [Integer, NilClass], site_id: [Integer, NilClass], route_id: [Integer, NilClass],
                title: String, date: String, season: String, start_minute: Integer, end_minute: Integer, notes: String },
      effort_records: { visit_id: Integer, active_minutes: Integer, observer_count: Integer, distance_m: Integer, covered_sites: String, weather: String, notes: String },
      encounters: { visit_id: Integer, site_id: Integer, title: String, occurred_minute: Integer, count: [Integer, NilClass], notes: String },
      taxon_labels: { project_id: Integer, common_name: String, latin_name: String, group: String, asset_key: String, notes: String },
      identification_proposals: { encounter_id: Integer, taxon_id: Integer, confidence: String, rationale: String }
    }.freeze
    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => err
      raise MK::ValidationError.new(details: err.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'This record has protected evidence or already exists.'
    end

    def self.find(table, id) = DB[table][id: id] || raise(MK::NotFound, "Missing #{table} record.")
    def self.dataset(table) = table == :photos ? DB[table].select(*(Photo.columns - [:data])) : DB[table]
    def self.rows(table, **scope) = dataset(table).where(scope).order(:id).all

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

    def self.project_id(table, row)
      return row[:id] if table == :projects
      return row[:project_id] if row[:project_id]
      return find(:visits, row[:visit_id])[:project_id] if row[:visit_id]
      return project_id(:encounters, find(:encounters, row[:encounter_id])) if row[:encounter_id]

      raise MK::BadRequest, 'This record has no project scope.'
    end

    def self.touch(project_id)
      project = Project[project_id]
      project.update(version: project.version + 1)
    end

    def self.defaults(table, input)
      [:description, :notes, :latin_name].each { |key| input[key] ||= '' if SCHEMAS.fetch(table).key?(key) }
      input[:count] = nil if table == :encounters && !input.key?(:count)
      input
    end

    def self.create(request, table)
      input = defaults(table, bounded(request.input.permit(**SCHEMAS.fetch(table))))
      transaction do
        input[:covered_sites] ||= JSON.generate([Catalog.find(:visits, input[:visit_id])[:site_id]]) if table == :effort_records && Catalog.find(:visits,
                                                                                                                                                 input[:visit_id])[:site_id]
        Validation.guard(table, input)
        input[:location_manifest] = Visits.locations(input) if table == :visits
        record = MODELS.fetch(table).create(input).values
        touch(project_id(table, record)) unless table == :projects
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
        touch(project_id(table, record)) unless table == :projects
        record
      end
    end

    def self.delete(request, table)
      transaction do
        old = find(table, request.path_params[:id])
        version!(old, request.input.permit(version: Integer))
        protect_site!(old[:id]) if table == :sites
        touch(project_id(table, old)) unless table == :projects
        MODELS.fetch(table)[old[:id]].destroy
        { deleted: true }
      end
    end

    def self.protect_site!(id)
      raise MK::Conflict, 'A route still references this site.' if rows(:route_definitions).any? { |r| Validation.ids(r[:site_ids]).include?(id) }
      raise MK::Conflict, 'A visit preserves this site.' if rows(:visits).any? { |v| JSON.parse(v[:location_manifest]).any? { |s| s['id'] == id } }
    end

    def self.index(request, table)
      page = request.page
      { records: dataset(table).order(:id).limit(page[:limit], page[:offset]).all, total: DB[table].count }
    end

    def self.show(request, table)
      record = find(table, request.path_params[:id])
      { record: table == :photos ? record.reject { |key, _value| key == :data } : record }
    end
  end
end
