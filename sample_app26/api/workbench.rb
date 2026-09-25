# frozen_string_literal: true

require 'digest'
module SampleApp26
  module Workbench
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all
    def self.ids(records) = records.map { |record| record[:id] }

    def self.group(sessions, records, prototypes)
      grouped = sessions.select { |session| session[:status] == 'closed' }.group_by do |session|
        scenario = JSON.parse(session[:setup])['scenario']
        [session[:prototype_id], Digest::SHA256.hexdigest(JSON.generate(scenario))]
      end
      grouped.map { |key, sample| comparison(key, sample, records, prototypes) }
    end

    def self.comparison(key, sample, records, prototypes)
      prototype_id, scenario_key = key
      totals = sample.map { |session| records[session[:id]][:scores].sum { |score| score[:effective] } }
      prototype = prototypes.find { |p| p[:id] == prototype_id }
      { prototype_id: prototype_id, scenario_key: scenario_key, scenario: JSON.parse(sample.first[:setup])['scenario'],
        rules: JSON.parse(prototype[:manifest])['rules'], sample_size: sample.length, session_ids: ids(sample), totals: totals,
        mean_total: totals.sum.fdiv(totals.length), minimum: totals.min, maximum: totals.max }
    end

    def self.record(game)
      definitions = rows(:component_definitions, game_id: game[:id])
      prototypes = rows(:prototype_manifests, game_id: game[:id])
      sessions = rows(:sessions, prototype_id: ids(prototypes))
      records = sessions.to_h { |session| [session[:id], Amendment.record(session)] }
      { game: game, rules: rows(:ruleset_revisions, game_id: game[:id]), definitions: definitions,
        revisions: rows(:component_revisions, definition_id: ids(definitions)), prototypes: prototypes,
        scenarios: rows(:scenarios, game_id: game[:id]), questions: rows(:test_questions, game_id: game[:id]),
        sessions: sessions, records: records, comparisons: group(sessions, records, prototypes) }
    end

    def self.load(request)
      games = rows(:games)
      id = request.input.integer(:game_id, default: games.first&.fetch(:id) || 0, min: 0)
      return { games: games, game: nil } if id.zero?

      Catalog.transaction { record(Catalog.find(:games, id)).merge(games: games) }
    end
  end
end
