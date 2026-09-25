# frozen_string_literal: true

module SampleApp27
  module Board
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all

    def self.ballot(round, user)
      return {} unless user && user[:role] == 'member'

      scope = { round_id: round[:id], account_id: user[:id] }
      submitted = DB[:submitted_ballots][scope]
      { draft: DB[:ballot_drafts][scope], submitted: submitted,
        submitted_choices: submitted ? DB[:ballot_choices].where(ballot_id: submitted[:id]).select_map(:project_id) : [] }
    end

    def self.facilitator_data(round)
      ballots = rows(:submitted_ballots, round_id: round[:id])
      { ballots: ballots.map { |ballot| ballot.slice(:id, :created_at) },
        ballot_decisions: rows(:ballot_decisions, ballot_id: ballots.map { |b| b[:id] }) }
    end

    def self.record(request, round, user)
      facilitator = user && user[:role] == 'facilitator'
      projects = rows(:project_proposals, round_id: round[:id])
      project_ids = projects.map { |p| p[:id] }
      counts = CatalogReads.visible_query(request, :count_runs).where(round_id: round[:id]).order(:id).all
      { round: round, projects: projects, costs: rows(:cost_revisions, project_id: project_ids),
        eligibility: rows(:eligibility_decisions, project_id: project_ids), rules: DB[:rule_snapshots][round_id: round[:id]],
        counts: counts.map { |count| count.reject { |key, _value| key == :inputs } },
        allocations: rows(:allocation_entries, count_id: counts.map { |c| c[:id] }), results: rows(:result_snapshots, round_id: round[:id]) }
        .merge(ballot(round, user)).merge(facilitator ? facilitator_data(round) : {})
    end

    def self.load(request)
      user = Auth.user(request)
      rounds = CatalogReads.visible_query(request, :rounds).order(:id).all
      id = request.input.integer(:round_id, default: rounds.first&.fetch(:id) || 0, min: 0)
      base = { user: user && Auth.public_user(user), rounds: rounds }
      return base.merge(round: nil) if id.zero?

      round = rounds.find { |record| record[:id] == id } or raise MK::NotFound
      Catalog.transaction { base.merge(record(request, round, user)) }
    end
  end
end
