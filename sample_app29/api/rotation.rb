# frozen_string_literal: true

module SampleApp29
  module Rotation
    def self.previous(season)
      seasons = DB[:seasons].where(garden_id: season[:garden_id], status: 'published').where { year < season[:year] }
      prior = seasons.order(Sequel.desc(:year)).first
      prior ? JSON.parse(DB[:allocation_snapshots][season_id: prior[:id]][:manifest]) : nil
    end

    def self.conflicts(assignment, family_id)
      season = Catalog.season_for(:plot_assignments, assignment)
      prior = previous(season)
      return [] unless prior

      cells = Plots.ids(assignment[:cells])
      prior['plots'].flat_map do |plot|
        overlap = cells & JSON.parse(plot['assignment']['cells'])
        next [] if overlap.empty?

        rules = DB[:rotation_rules].where(garden_id: season[:garden_id], from_family_id: plot['family']['id'], to_family_id: family_id).order(:id).all
        rules.map { |rule| rule.merge(cells: overlap, previous_year: prior['season']['year'], previous_family: plot['family']['name']) }
      end
    end

    def self.validate!(data)
      assignment = Catalog.find(:plot_assignments, data[:assignment_id])
      season = Catalog.season_for(:plot_assignments, assignment)
      Validation.same_garden!(:crop_families, data[:family_id], season[:garden_id])
      issues = conflicts(assignment, data[:family_id])
      blocked = issues.find { |issue| issue[:severity] == 'block' }
      raise MK::Conflict, "Crop-history conflict: #{blocked[:reason]} Choose another family or plot." if blocked
      raise MK::Conflict, 'This crop succession has a warning. Record an acknowledgement before saving.' if issues.any? && data.fetch(:warning_ack, '').strip.empty?

      issues
    end
  end
end
