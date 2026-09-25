# frozen_string_literal: true

module SampleApp27
  module Voting
    INPUT = { action: String, id: Integer, version: Integer, choices: String, tie_order: String,
              count_id: Integer, ballot_id: Integer, decision: String, reason: String, title: String }.freeze
    MEMBER_ACTIONS = [:save_draft, :submit].freeze
    FACILITATOR_ACTIONS = [:open, :close, :count, :publish, :review_ballot].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a Common Ground action.' unless (MEMBER_ACTIONS + FACILITATOR_ACTIONS).include?(action)

      user = Auth.require_user!(request, MEMBER_ACTIONS.include?(action) ? 'member' : 'facilitator')
      Catalog.transaction { { record: public_send(action, input, user) } }
    end

    def self.positive_id?(id) = id.is_a?(Integer) && id.positive?

    def self.ids(text)
      data = JSON.parse(text.to_s)
      valid = data.is_a?(Array) && data.length <= 24 && data.all? { |id| positive_id?(id) } && data.uniq == data
      raise MK::BadRequest, 'Use a list of distinct project IDs, at most 24.' unless valid

      data
    rescue JSON::ParserError
      raise MK::BadRequest, 'Project choices must be a JSON array.'
    end

    def self.eligible_projects(round)
      projects = DB[:project_proposals].where(round_id: round[:id]).order(:id).all
      projects.filter_map do |project|
        decision = DB[:eligibility_decisions].where(project_id: project[:id]).order(:id).last
        raise MK::Conflict, 'Review eligibility for every project before opening voting.' unless decision
        next unless decision[:decision] == 'eligible'

        cost = DB[:cost_revisions].where(project_id: project[:id]).order(:id).last
        raise MK::Conflict, 'Every eligible project needs a cost revision.' unless cost

        { project: project, cost: cost, eligibility: decision }
      end
    end

    def self.open(input, _user)
      round = Catalog.find(:rounds, input[:id])
      Catalog.version!(round, input)
      Catalog.draft!(round)
      projects = eligible_projects(round)
      order = ids(input[:tie_order])
      eligible = projects.map { |entry| entry[:project][:id] }
      raise MK::Conflict, 'Freeze an order containing every eligible project once, with 1 to 24 projects.' if eligible.empty? || order.sort != eligible.sort

      manifest = { round: round, budget_cents: round[:budget_cents], projects: projects, tie_order: order, algorithm: 'approval-descending-then-frozen-order-greedy-v1' }
      RuleSnapshot.create(round_id: round[:id], manifest: JSON.generate(Output.json(manifest)))
      Round[round[:id]].update(status: 'voting', version: round[:version] + 1).values
    end

    def self.voting_round(id)
      round = Catalog.find(:rounds, id)
      raise MK::Conflict, 'This round is not accepting ballots.' unless round[:status] == 'voting'

      round
    end

    def self.valid_choices(round, text)
      choices = ids(text)
      frozen = JSON.parse(DB[:rule_snapshots][round_id: round[:id]][:manifest])
      eligible = frozen['projects'].map { |entry| entry['project']['id'] }
      raise MK::BadRequest, 'A choice is not eligible in this round.' unless (choices - eligible).empty?

      choices
    end

    def self.unsubmitted!(round_id, account_id)
      raise MK::Conflict, 'This account has already submitted its one ballot for this round.' if DB[:submitted_ballots][round_id: round_id, account_id: account_id]
    end

    def self.save_draft(input, user)
      round = voting_round(input[:id])
      unsubmitted!(round[:id], user[:id])
      choices = valid_choices(round, input[:choices])
      draft = DB[:ballot_drafts][round_id: round[:id], account_id: user[:id]]
      if draft
        Catalog.version!(draft, input)
        BallotDraft[draft[:id]].update(choices: JSON.generate(choices), version: draft[:version] + 1).values
      else
        raise MK::Conflict, 'A new ballot draft starts at version zero.' unless input.fetch(:version, -1).zero?

        BallotDraft.create(round_id: round[:id], account_id: user[:id], choices: JSON.generate(choices)).values
      end
    end

    def self.submit(input, user)
      round = voting_round(input[:id])
      unsubmitted!(round[:id], user[:id])
      draft = DB[:ballot_drafts][round_id: round[:id], account_id: user[:id]] or raise MK::Conflict, 'Save a ballot draft before submitting.'
      Catalog.version!(draft, input)
      choices = valid_choices(round, draft[:choices])
      ballot = SubmittedBallot.create(round_id: round[:id], account_id: user[:id])
      choices.each { |id| BallotChoice.create(ballot_id: ballot.id, project_id: id) }
      { ballot: ballot.values, choices: choices }
    end

    def self.close(input, _user)
      round = voting_round(input[:id])
      Catalog.version!(round, input)
      Round[round[:id]].update(status: 'closed', version: round[:version] + 1).values
    end

    def self.count(input, _user) = Counting.run(input)
    def self.publish(input, _user) = Counting.publish(input)

    def self.review_ballot(input, user)
      round = Counting.closed_round(input)
      ballot = Catalog.find(:submitted_ballots, input[:ballot_id])
      raise MK::BadRequest, 'This ballot belongs to another round.' unless ballot[:round_id] == round[:id]
      raise MK::BadRequest, 'Choose included or excluded.' unless ['included', 'excluded'].include?(input[:decision])

      latest = DB[:ballot_decisions].where(ballot_id: ballot[:id]).order(:id).last
      current = latest ? latest[:decision] : 'included'
      raise MK::Conflict, 'This ballot already has that counting status.' if current == input[:decision]

      decision = BallotDecision.create(input.slice(:ballot_id, :decision, :reason).merge(reviewer_id: user[:id])).values
      Round[round[:id]].update(version: round[:version] + 1)
      decision
    end
  end
end
