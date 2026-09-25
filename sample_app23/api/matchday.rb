# frozen_string_literal: true

module SampleApp23
  module Matchday
    def self.index(r)
      id = r.input.integer(:competition_id, default: 0, min: 0)
      competitions = DB[:competitions].order(:id).all
      comp = id.positive? ? Catalog.find(:competitions, id) : competitions.first
      return { competitions: competitions, competition: nil, teams: [], fixtures: [], standings: [] } unless comp
      id = comp[:id]
      stages = DB[:stages].where(competition_id: id).order(:id).all
      fixtures = DB[:fixtures].where(competition_id: id).exclude(status: 'void').order(:starts_at, :id).all.map { |f| decorate(f) }
      { competitions: competitions, competition: comp, stages: stages, teams: DB[:teams].where(competition_id: id).order(:name).all,
        players: DB[:players].where(competition_id: id).order(:name).all, memberships: DB[:memberships].where(competition_id: id).order(:shirt_number).all,
        venues: DB[:venues].where(competition_id: id).order(:id).all, windows: DB[:availability_windows].where(competition_id: id).order(:starts_at).all,
        fixtures: fixtures, standings: Standings.rows(id), slots: DB[:bracket_slots].where(competition_id: id).order(:round, :position).all,
        reviews: DB[:competition_reviews].where(competition_id: id).order(Sequel.desc(:id)).all,
        events: DB[:activity_events].where(competition_id: id).order(Sequel.desc(:id)).limit(40).all }
    end
    def self.decorate(fixture)
      fixture.merge(home: Catalog.find(:teams, fixture[:home_team_id]), away: Catalog.find(:teams, fixture[:away_team_id]),
                    venue: Catalog.find(:venues, fixture[:venue_id]), result: Standings.latest(fixture[:id]),
                    conflicts: ['draft', 'scheduled'].include?(fixture[:status]) ? Operations.conflicts(fixture) : [])
    end
    def self.dossier(id)
      fixture = Catalog.find(:fixtures, id)
      results = DB[:result_submissions].where(fixture_id: id).order(Sequel.desc(:id)).all
      memberships = DB[:memberships].where(team_id: [fixture[:home_team_id], fixture[:away_team_id]]).order(:team_id, :shirt_number).all.map do |m|
        m.merge(player: Catalog.find(:players, m[:player_id]))
      end
      { fixture: decorate(fixture), stage: Catalog.find(:stages, fixture[:stage_id]), memberships: memberships,
        lineups: DB[:lineup_entries].where(fixture_id: id).all, results: results,
        disputes: DB[:disputes].where(result_submission_id: results.map { |v| v[:id] }).all,
        decisions: DB[:result_decisions].where(result_submission_id: results.map { |v| v[:id] }).all }
    end
  end
end
