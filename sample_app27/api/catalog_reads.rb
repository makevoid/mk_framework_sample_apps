# frozen_string_literal: true

module SampleApp27
  module CatalogReads
    def self.visible_query(request, table)
      return DB[table] if Auth.user(request)&.fetch(:role) == 'facilitator'

      rounds = DB[:rounds].exclude(status: 'draft').select(:id)
      case table
      when :rounds then DB[table].where(id: rounds)
      when :cost_revisions, :eligibility_decisions then DB[table].where(project_id: DB[:project_proposals].where(round_id: rounds).select(:id))
      when :count_runs then DB[table].where(id: DB[:result_snapshots].select(:count_id))
      when :allocation_entries then DB[table].where(count_id: DB[:result_snapshots].select(:count_id))
      else DB[table].where(round_id: rounds)
      end
    end

    def self.public_record(request, table, record)
      return record unless table == :count_runs && Auth.user(request)&.fetch(:role) != 'facilitator'

      record.reject { |key, _value| key == :inputs }
    end

    def self.index(request, table)
      query = visible_query(request, table)
      page = request.page
      { records: query.order(:id).limit(page[:limit], page[:offset]).all.map { |record| public_record(request, table, record) }, total: query.count }
    end

    def self.show(request, table)
      record = visible_query(request, table)[id: request.path_params[:id]] or raise MK::NotFound
      { record: public_record(request, table, record) }
    end
  end
end
