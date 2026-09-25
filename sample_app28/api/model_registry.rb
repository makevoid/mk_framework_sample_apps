# frozen_string_literal: true

module SampleApp28
  MODELS = {
    worlds: World,
    habitat_cells: HabitatCell,
    species: Species,
    feeding_rules: FeedingRule,
    rule_revisions: RuleRevision,
    scenario_snapshots: ScenarioSnapshot,
    runs: Run,
    interventions: Intervention,
    turn_states: TurnState,
    population_events: PopulationEvent
  }.freeze
end
