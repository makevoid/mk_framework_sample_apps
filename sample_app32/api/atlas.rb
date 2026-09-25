# frozen_string_literal: true

module SampleApp32
  module Atlas
    def self.read(request)
      input = [:project_id, :visit_id, :encounter_id, :snapshot_id, :compare_id].to_h { |key| [key, request.input.integer(key, default: 0, min: 0)] }
      Catalog.transaction { workspace(input) }
    end

    def self.workspace(input)
      projects = Catalog.rows(:projects)
      project = input[:project_id].zero? ? projects.first : Catalog.find(:projects, input[:project_id])
      return { projects: projects, project: nil } unless project

      selection(project, input).merge(projects: projects)
    end

    def self.selection(project, input)
      visits = Catalog.rows(:visits, project_id: project[:id])
      visit = input[:visit_id].zero? ? visits.first : Catalog.find(:visits, input[:visit_id])
      Validation.same_project!(visit, project[:id]) if visit
      encounter = choose_encounter(input[:encounter_id], visit, project)
      base(project).merge(visits: visits, visit: visit, encounter: encounter,
                          detail: encounter && Evidence.state(encounter), visit_data: visit && visit_data(visit))
                   .merge(snapshot_selection(project, input))
    end

    def self.snapshot_selection(project, input)
      snapshot = input[:snapshot_id].zero? ? nil : Catalog.find(:summary_snapshots, input[:snapshot_id])
      Validation.same_project!(snapshot, project[:id]) if snapshot
      { snapshot: snapshot, comparison: comparison(snapshot, input[:compare_id]) }
    end

    def self.base(project)
      { project: project, sites: Catalog.rows(:sites, project_id: project[:id]), routes: Catalog.rows(:route_definitions, project_id: project[:id]),
        protocols: Catalog.rows(:survey_protocols, project_id: project[:id]), taxa: Catalog.rows(:taxon_labels, project_id: project[:id]),
        snapshots: Catalog.rows(:summary_snapshots, project_id: project[:id]) }
    end

    def self.choose_encounter(id, visit, project)
      return nil unless visit

      encounter = id.zero? ? DB[:encounters].where(visit_id: visit[:id]).order(:id).first : Catalog.find(:encounters, id)
      if encounter
        owner = Catalog.find(:visits, encounter[:visit_id])
        Validation.same_project!(owner, project[:id])
        raise MK::Conflict, 'Choose an encounter from this visit.' unless owner[:id] == visit[:id]
      end
      encounter
    end

    def self.visit_data(visit)
      groups = Catalog.rows(:duplicate_groups, visit_id: visit[:id]).map { |group| group.merge(members: Duplicates.members(group[:id])) }
      { effort: DB[:effort_records][visit_id: visit[:id]], locations: JSON.parse(visit[:location_manifest]),
        encounters: Catalog.rows(:encounters, visit_id: visit[:id]).map { |row| row.merge(identification: Evidence.state(row)) },
        duplicate_groups: groups, excluded: Duplicates.excluded(visit[:id]) }
    end

    def self.comparison(snapshot, id)
      return nil if id.zero? || !snapshot

      Summaries.compare(snapshot, Catalog.find(:summary_snapshots, id))
    end
  end
end
