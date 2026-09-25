# frozen_string_literal: true

require 'json'
module SampleApp23
  module Standings
    def self.rows(competition_id)
      comp = Catalog.find(:competitions, competition_id)
      league = DB[:stages][competition_id: competition_id, kind: 'league']
      teams = DB[:teams].where(competition_id: competition_id).all
      rows = teams.to_h { |team| [team[:id], team.merge(played: 0, won: 0, drawn: 0, lost: 0, gf: 0, ga: 0, gd: 0, points: 0, form: [])] }
      DB[:fixtures].where(stage_id: league && league[:id]).exclude(status: 'void').order(:starts_at, :id).each do |fixture|
        result = confirmed(fixture[:id])
        next unless result
        home, away = rows[fixture[:home_team_id]], rows[fixture[:away_team_id]]
        next unless home && away
        apply(home, result[:home_score], result[:away_score], comp)
        apply(away, result[:away_score], result[:home_score], comp)
      end
      order = JSON.parse(comp[:tie_order])
      rows.values.sort_by { |row| [-row[:points], -row[:gd], -row[:gf], order.index(row[:id]) || 999, row[:id]] }.each_with_index.map do |row, index|
        row.merge(rank: index + 1, tied: rows.values.any? { |other| other[:id] != row[:id] && signature(row) == signature(other) })
      end
    end
    def self.signature(row) = [row[:points], row[:gd], row[:gf]]
    def self.apply(row, own, other, comp)
      row[:played] += 1
      row[:gf] += own; row[:ga] += other; row[:gd] = row[:gf] - row[:ga]
      outcome = own > other ? 'W' : own == other ? 'D' : 'L'
      row[{ 'W' => :won, 'D' => :drawn, 'L' => :lost }.fetch(outcome)] += 1
      row[:points] += outcome == 'W' ? comp[:win_points] : outcome == 'D' ? comp[:draw_points] : 0
      row[:form] = (row[:form] + [outcome]).last(5)
    end
    def self.confirmed(fixture_id) = DB[:result_submissions].where(fixture_id: fixture_id, status: 'confirmed').order(Sequel.desc(:id)).first
    def self.latest(fixture_id) = DB[:result_submissions].where(fixture_id: fixture_id).order(Sequel.desc(:id)).first
    def self.winner(fixture_id)
      fixture = Catalog.find(:fixtures, fixture_id)
      return nil if fixture[:status] == 'void'
      result = confirmed(fixture_id)
      return nil unless result
      return result[:winner_team_id] if result[:home_score] == result[:away_score]
      result[:home_score] > result[:away_score] ? fixture[:home_team_id] : fixture[:away_team_id]
    end
  end
end
