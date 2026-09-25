# frozen_string_literal: true

require_relative '../app'
module SampleApp29
  module Seeds
    def self.run
      Catalog.transaction do
        return unless Garden.empty?

        garden = Garden.create(name: 'The Common Patch', description: 'A fictional neighborhood allotment, shared one growing season at a time.', width: 6, height: 4)
        24.times { |i| BedCell.create(garden_id: garden.id, x: i % 6, y: i / 6, kind: i % 6 == 2 ? 'path' : 'bed') }
        households = households(garden.id)
        families = families(garden.id)
        seasons(garden, households, families)
      end
    end

    def self.seasons(garden, households, families)
      first = season(garden.id, 2025, households)
      previous = AllocationDraft.create(season_id: first.id, name: 'Last year’s patchwork', explanation: 'A preserved fictional season for comparing plots and crop families.')
      plots(previous.id, households, families, previous: true)
      Publication.publish(id: previous.id, version: 1, garden_version: 1, title: 'Our 2025 garden')
      water(first.id, previous.id)
      next_season = season(garden.id, 2026, households)
      current = AllocationDraft.create(season_id: next_season.id, name: 'A little room to grow',
                                       explanation: 'Keep households close where possible; leave one application for the coordinator to complete in the demo.')
      plots(current.id, households, families, previous: false)
      WaterQuota.create(season_id: next_season.id, week: 18, budget_liters: 1000)
      WaterQuota.create(season_id: next_season.id, week: 19, budget_liters: 600)
    end

    def self.households(garden_id)
      [['Olive & Sam', 'sage'], ['Jun & Marisol', 'clay'], ['Remy’s household', 'lilac'], ['Noor & Alex', 'ochre']].map do |name, color|
        Household.create(garden_id: garden_id, name: name, color: color, description: 'Fictional neighbors sharing a small community garden.')
      end
    end

    def self.families(garden_id)
      names = [['Leafy greens', 'leafy'], ['Roots & bulbs', 'roots'], ['Peas & beans', 'legumes'], ['Fruiting crops', 'fruiting'], ['Kitchen herbs', 'herbs'],
               ['Flowers', 'flowers']]
      families = names.map do |name, asset|
        CropFamily.create(garden_id: garden_id, name: name, asset_key: asset, notes: 'Illustrative crop grouping for this local simulation, not agronomic advice.')
      end
      families.first(4).each do |family|
        RotationRule.create(garden_id: garden_id, from_family_id: family.id, to_family_id: family.id, severity: 'block',
                            reason: 'This fictional garden avoids repeating the same crop family on the same cells in consecutive recorded seasons.')
      end
      RotationRule.create(garden_id: garden_id, from_family_id: families[3].id, to_family_id: families[0].id, severity: 'warn',
                          reason: 'The local demonstration rule asks for a reviewed plan before leafy greens follow fruiting crops.')
      families
    end

    def self.season(garden_id, year, households)
      season = Season.create(garden_id: garden_id, year: year, name: "The #{year} growing season")
      households.each_with_index do |household, index|
        Application.create(season_id: season.id, household_id: household.id, min_cells: 3, max_cells: 5,
                           preferred_household_id: index < 2 ? households[index + 2].id : nil,
                           notes: 'A connected patch with room for a few favorite crops and a neighbor nearby.')
      end
      season
    end

    def self.plots(draft_id, households, families, previous:)
      cells = [[1, 2, 7, 8], [4, 5, 10, 11], [13, 14, 19, 20], [16, 17, 22, 23]]
      family_order = previous ? [0, 1, 2, 3] : [2, 0, 3]
      family_order.each_with_index do |family, index|
        assignment = PlotAssignment.create(draft_id: draft_id, household_id: households[index].id,
                                           title: ['The north border', 'The sunny corner', 'The quiet patch', 'The shared edge'][index], cells: cells[index].to_json)
        PlantingPlan.create(assignment_id: assignment.id, family_id: families[family].id, notes: 'A fictional household planting plan for this season.')
      end
    end

    def self.water(season_id, draft_id)
      quota = WaterQuota.create(season_id: season_id, week: 18, budget_liters: 1000)
      assignment = PlotAssignment.where(draft_id: draft_id).first
      reservation = Water.reserve(id: quota.id, version: 1, assignment_id: assignment.id, liters: 400, notes: 'Fictional weekly reservation.')
      Water.record('use', id: reservation[:id], version: 1, liters: 100, notes: 'Recorded manual use.')
      Water.record('release', id: reservation[:id], version: 2, liters: 50, notes: 'Released unused planned water.')
    end
  end
end
