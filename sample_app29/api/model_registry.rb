# frozen_string_literal: true

module SampleApp29
  MODELS = {
    gardens: Garden,
    bed_cells: BedCell,
    seasons: Season,
    households: Household,
    applications: Application,
    allocation_drafts: AllocationDraft,
    plot_assignments: PlotAssignment,
    crop_families: CropFamily,
    rotation_rules: RotationRule,
    planting_plans: PlantingPlan,
    water_quotas: WaterQuota,
    water_reservations: WaterReservation,
    usage_entries: UsageEntry,
    allocation_snapshots: AllocationSnapshot
  }.freeze
end
