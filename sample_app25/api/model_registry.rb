# frozen_string_literal: true

module SampleApp25
  MODELS = {
    research_trees: ResearchTree, people: Person, names: Name, events: Event,
    participations: Participation, sources: Source, excerpts: Excerpt,
    relationship_claims: RelationshipClaim, claim_evidence: ClaimEvidence,
    review_decisions: ReviewDecision, identity_merge_proposals: IdentityMergeProposal,
    merge_events: MergeEvent, tree_snapshots: TreeSnapshot
  }.freeze
end
