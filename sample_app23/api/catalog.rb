# frozen_string_literal: true

module SampleApp23
  module Catalog
    MODELS = { competitions: Competition, stages: Stage, teams: Team, players: Player, memberships: Membership, venues: Venue,
               availability_windows: AvailabilityWindow, fixtures: Fixture, lineup_entries: LineupEntry, result_submissions: ResultSubmission,
               disputes: Dispute, result_decisions: ResultDecision, bracket_slots: BracketSlot, competition_reviews: CompetitionReview, activity_events: ActivityEvent }.freeze
    SCHEMAS = {
      competitions: { name: String, season: String, win_points: Integer, draw_points: Integer },
      stages: { competition_id: Integer, name: String, kind: String },
      teams: { competition_id: Integer, name: String, code: String, color: String, home: String },
      players: { competition_id: Integer, name: String, position: String },
      memberships: { competition_id: Integer, team_id: Integer, player_id: Integer, shirt_number: Integer },
      venues: { competition_id: Integer, name: String, address: String, surface: String },
      availability_windows: { competition_id: Integer, venue_id: Integer, starts_at: String, ends_at: String }
    }.freeze
    def self.transaction(&block)
      DB.transaction(mode: :immediate, &block)
    rescue Sequel::ValidationFailed => error
      raise MK::ValidationError.new(details: error.model.errors)
    rescue Sequel::ConstraintViolation
      raise MK::Conflict, 'Duplicate entry or record with protected history.'
    end
    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table.to_s.tr('_', ' ')} record"
    end
    def self.scoped(table, id, competition_id)
      record = find(table, id)
      raise MK::Conflict, 'This record belongs to another competition.' unless record[:competition_id] == competition_id
      record
    end
    def self.version!(record, input)
      raise MK::BadRequest, 'version is required' unless input.key?(:version)
      raise MK::Conflict, 'This record changed. Reload before editing.' unless input[:version] == record[:version]
    end
    def self.index(r, table)
      page = r.page
      ds = DB[table]
      if table != :competitions
        id = r.input.integer(:competition_id, default: 0, min: 0)
        ds = ds.where(competition_id: id) if id.positive?
      end
      q = r.params['q'].to_s.strip[0, 120]
      if !q.empty? && MODELS[table].columns.include?(:name)
        ds = ds.where(Sequel.ilike(:name, "%#{ds.escape_like(q)}%"))
      end
      { records: ds.order(:id).limit(page[:limit], page[:offset]).all, total: ds.count }
    end
    def self.show(r, table) = { record: find(table, r.path_params[:id]) }
    def self.attrs(r, table)
      values = r.input.permit(**SCHEMAS.fetch(table))
      values.each do |key, value|
        raise MK::BadRequest, 'Text is limited to 2000 characters.' if value.is_a?(String) && value.length > 2000
        values[key] = value.strip if value.is_a?(String)
        values[key] = Operations.time(value) if [:starts_at, :ends_at].include?(key)
      end
      values
    end
    def self.guard(table, record, values)
      if table == :competitions
        raise MK::Conflict, 'Competition rules freeze when fixtures are generated.' if record && record[:status] != 'planning'
        return
      end
      id = record ? record[:competition_id] : values[:competition_id]
      comp = find(:competitions, id)
      raise MK::Conflict, 'Records cannot move between competitions.' if record && values[:competition_id] && id != values[:competition_id]
      if [:stages, :teams].include?(table)
        raise MK::Conflict, 'Teams and stages freeze when fixtures are generated.' unless comp[:status] == 'planning'
      end
      if [:memberships, :players].include?(table)
        raise MK::Conflict, 'Rosters are locked after a stage starts.' if DB[:stages].where(competition_id: id, status: 'started').any?
      end
      merged = (record || {}).merge(values)
      if table == :memberships
        scoped(:teams, merged[:team_id], id)
        scoped(:players, merged[:player_id], id)
      end
      if table == :availability_windows
        scoped(:venues, merged[:venue_id], id)
        raise MK::Conflict, 'Availability is protected after fixtures are published.' if DB[:fixtures].where(competition_id: id).exclude(status: ['draft', 'void']).any?
      end
    end
    def self.create(r, table)
      values = attrs(r, table)
      transaction do
        guard(table, nil, values)
        record = MODELS.fetch(table).create(values).values
        if table == :competitions
          Stage.create(competition_id: record[:id], name: 'League phase', kind: 'league')
          Stage.create(competition_id: record[:id], name: 'Final four', kind: 'knockout')
        end
        record
      end
    end
    def self.update(r, table)
      values = attrs(r, table)
      transaction do
        record = find(table, r.path_params[:id])
        version!(record, r.input.permit(version: Integer))
        guard(table, record, values)
        MODELS.fetch(table)[record[:id]].set(values.merge(version: record[:version] + 1)).save.values
      end
    end
    def self.delete(r, table)
      transaction do
        record = find(table, r.path_params[:id])
        version!(record, r.input.permit(version: Integer))
        guard(table, record, {})
        if table == :competitions
          raise MK::Conflict, 'Remove teams and venues before deleting the competition.' if DB[:teams].where(competition_id: record[:id]).any? || DB[:venues].where(competition_id: record[:id]).any? || DB[:players].where(competition_id: record[:id]).any?
          DB[:stages].where(competition_id: record[:id]).delete
        end
        MODELS.fetch(table)[record[:id]].destroy
        { deleted: true }
      end
    end
  end
end
