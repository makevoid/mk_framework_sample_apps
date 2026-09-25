# frozen_string_literal: true

module SampleApp27
  MODELS = {
    rounds: Round,
    project_proposals: ProjectProposal,
    cost_revisions: CostRevision,
    eligibility_decisions: EligibilityDecision,
    participant_accounts: ParticipantAccount,
    auth_sessions: AuthSession,
    ballot_drafts: BallotDraft,
    submitted_ballots: SubmittedBallot,
    ballot_choices: BallotChoice,
    rule_snapshots: RuleSnapshot,
    ballot_decisions: BallotDecision,
    count_runs: CountRun,
    allocation_entries: AllocationEntry,
    result_snapshots: ResultSnapshot
  }.freeze
end
