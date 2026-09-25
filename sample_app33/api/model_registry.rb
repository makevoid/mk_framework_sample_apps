# frozen_string_literal: true

module SampleApp33
  MODELS = {
    neighborhoods: Neighborhood,
    scenario_revisions: ScenarioRevision,
    generators: Generator,
    supply_profiles: SupplyProfile,
    loads: Load,
    task_windows: TaskWindow,
    battery_definitions: BatteryDefinition,
    dispatch_policies: DispatchPolicy,
    battery_schedules: BatterySchedule,
    simulation_runs: SimulationRun,
    interval_states: IntervalState,
    energy_ledger_entries: EnergyLedgerEntry,
    task_states: TaskState
  }.freeze
end
