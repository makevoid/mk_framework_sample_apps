# frozen_string_literal: true

module SampleApp32
  MODELS = {
    projects: Project,
    sites: Site,
    route_definitions: RouteDefinition,
    survey_protocols: SurveyProtocol,
    visits: Visit,
    effort_records: EffortRecord,
    encounters: Encounter,
    taxon_labels: TaxonLabel,
    identification_proposals: IdentificationProposal,
    review_decisions: ReviewDecision,
    duplicate_groups: DuplicateGroup,
    duplicate_members: DuplicateMember,
    photos: Photo,
    summary_snapshots: SummarySnapshot
  }.freeze
end
