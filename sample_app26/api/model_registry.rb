# frozen_string_literal: true

module SampleApp26
  MODELS = {
    games: Game,
    ruleset_revisions: RulesetRevision,
    component_definitions: ComponentDefinition,
    component_revisions: ComponentRevision,
    prototype_manifests: PrototypeManifest,
    scenarios: Scenario,
    test_questions: TestQuestion,
    sessions: Session,
    seats: Seat,
    turn_events: TurnEvent,
    score_entries: ScoreEntry,
    observations: Observation,
    session_amendments: SessionAmendment
  }.freeze
end
