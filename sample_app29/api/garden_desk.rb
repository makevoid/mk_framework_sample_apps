# frozen_string_literal: true

module SampleApp29
  module GardenDesk
    def self.rows(table, **scope) = DB[table].where(scope).order(:id).all
    def self.ids(rows) = rows.map { |row| row[:id] }

    def self.load(request)
      gardens = rows(:gardens)
      garden_id = request.input.integer(:garden_id, default: gardens.first&.fetch(:id) || 0, min: 0)
      season_id = request.input.integer(:season_id, default: 0, min: 0)
      draft_id = request.input.integer(:draft_id, default: 0, min: 0)
      return { gardens: gardens, garden: nil } if garden_id.zero?

      Catalog.transaction { record(Catalog.find(:gardens, garden_id), season_id, draft_id).merge(gardens: gardens) }
    end

    def self.record(garden, season_id, draft_id)
      seasons = DB[:seasons].where(garden_id: garden[:id]).order(:year).all
      season = season_id.zero? ? seasons.last : seasons.find { |s| s[:id] == season_id }
      raise MK::NotFound, 'Choose a season in this garden.' if !season_id.zero? && !season

      base = { garden: garden, seasons: seasons, season: season, cells: rows(:bed_cells, garden_id: garden[:id]),
               households: rows(:households, garden_id: garden[:id]), families: rows(:crop_families, garden_id: garden[:id]),
               rotation_rules: rows(:rotation_rules, garden_id: garden[:id]), snapshots: rows(:allocation_snapshots, season_id: ids(seasons)) }
      season ? base.merge(season_record(season, draft_id)) : base
    end

    def self.preserved_review(snapshot)
      record = JSON.parse(snapshot[:manifest])
      { errors: [], neighbor_warnings: record['neighbor_warnings'], unassigned: record['unassigned'], assignments: record['plots'].map { |plot| plot['assignment'] } }
    end

    def self.selected_draft(season, draft_id)
      drafts = rows(:allocation_drafts, season_id: season[:id])
      published = DB[:allocation_snapshots][season_id: season[:id]]
      draft_id = published[:draft_id] if published
      draft = draft_id.zero? ? drafts.last : drafts.find { |d| d[:id] == draft_id }
      raise MK::NotFound, 'Choose a draft in this season.' if !draft_id.zero? && !draft

      [drafts, draft, published]
    end

    def self.review_for(draft, published)
      return preserved_review(published) if published

      draft ? Publication.review(draft) : nil
    end

    def self.water_records(season_id)
      quotas = rows(:water_quotas, season_id: season_id)
      reservations = DB[:water_reservations].where(quota_id: ids(quotas)).select_map(:id)
      { water: quotas.map { |quota| Water.summary(quota) }, usage: rows(:usage_entries, reservation_id: reservations) }
    end

    def self.season_record(season, draft_id)
      drafts, draft, published = selected_draft(season, draft_id)
      assignments = rows(:plot_assignments, draft_id: draft&.fetch(:id))
      plans = rows(:planting_plans, assignment_id: ids(assignments))
      { drafts: drafts, draft: draft, assignments: assignments, plans: plans, applications: rows(:applications, season_id: season[:id]),
        review: review_for(draft, published), previous: Rotation.previous(season) }.merge(water_records(season[:id]))
    end
  end
end
