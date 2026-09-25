# frozen_string_literal: true

module SampleApp31
  MODELS = {
    networks: Network,
    scenario_revisions: ScenarioRevision,
    water_nodes: WaterNode,
    channels: Channel,
    reservoirs: Reservoir,
    demand_profiles: DemandProfile,
    allocation_rules: AllocationRule,
    simulation_runs: SimulationRun,
    turn_inputs: TurnInput,
    flow_entries: FlowEntry,
    storage_states: StorageState,
    shortage_events: ShortageEvent
  }.freeze
end
