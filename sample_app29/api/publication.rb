# frozen_string_literal: true

require 'digest'
module SampleApp29
  module Publication
    INPUT = { action: String, id: Integer, version: Integer, garden_version: Integer, title: String, assignment_id: Integer, liters: Integer, notes: String }.freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s
      raise MK::BadRequest, 'Choose publish, reserve, use or release.' unless ['publish', 'reserve', 'use', 'release'].include?(action)

      Catalog.transaction { { record: action == 'publish' ? publish(input) : Water.perform(action, input) } }
    end

    def self.review(draft)
      season = Catalog.find(:seasons, draft[:season_id])
      assignments = DB[:plot_assignments].where(draft_id: draft[:id]).order(:id).all
      applications = DB[:applications].where(season_id: season[:id]).order(:id).all
      errors = assignments.filter_map { |assignment| plot_error(assignment) }
      errors << 'Assign at least one household before publishing.' if assignments.empty?
      neighbors = errors.empty? ? Plots.neighbor_warnings(assignments, applications) : []
      unassigned = applications.reject { |application| assignments.any? { |assignment| assignment[:household_id] == application[:household_id] } }
      { errors: errors, neighbor_warnings: neighbors, unassigned: unassigned, assignments: assignments }
    end

    def self.plot_error(assignment)
      Plots.validate!(assignment, assignment, publishing: true)
      plan = DB[:planting_plans][assignment_id: assignment[:id]] or return 'Every assigned plot needs a planting plan.'
      Rotation.validate!(plan)
      nil
    rescue MK::BadRequest, MK::Conflict => err
      err.message
    end

    def self.publish(input)
      draft = Catalog.find(:allocation_drafts, input[:id])
      Catalog.version!(draft, input)
      season = Catalog.find(:seasons, draft[:season_id])
      Catalog.planning!(season)
      garden = Catalog.find(:gardens, season[:garden_id])
      Catalog.version!(garden, version: input[:garden_version])
      later = DB[:seasons].where(garden_id: garden[:id], status: 'published').where { year >= season[:year] }
      raise MK::Conflict, 'Publish seasons in chronological order; later published history cannot be rewritten.' unless later.empty?

      review = review(draft)
      raise MK::Conflict, review[:errors].join(' ') unless review[:errors].empty?

      seal(draft, season, garden, review, input[:title])
    end

    def self.manifest(draft, season, garden, review)
      { garden: garden, season: season, draft: draft, cells: DB[:bed_cells].where(garden_id: garden[:id]).order(:id).all,
        households: DB[:households].where(garden_id: garden[:id]).order(:id).all,
        applications: DB[:applications].where(season_id: season[:id]).order(:id).all,
        rotation_rules: DB[:rotation_rules].where(garden_id: garden[:id]).order(:id).all,
        plots: review[:assignments].map { |assignment| plot_record(assignment) },
        neighbor_warnings: review[:neighbor_warnings], unassigned: review[:unassigned] }
    end

    def self.plot_record(assignment)
      plan = DB[:planting_plans][assignment_id: assignment[:id]]
      { assignment: assignment, plan: plan, household: Catalog.find(:households, assignment[:household_id]),
        family: Catalog.find(:crop_families, plan[:family_id]), rotation_warnings: Rotation.conflicts(assignment, plan[:family_id]) }
    end

    def self.seal(draft, season, garden, review, title)
      text = JSON.generate(Output.json(manifest(draft, season, garden, review)))
      snapshot = AllocationSnapshot.create(season_id: season[:id], draft_id: draft[:id], title: title, manifest: text, fingerprint: Digest::SHA256.hexdigest(text)).values
      Season[season[:id]].update(status: 'published', version: season[:version] + 1)
      Garden[garden[:id]].update(version: garden[:version] + 1)
      snapshot
    end
  end
end
