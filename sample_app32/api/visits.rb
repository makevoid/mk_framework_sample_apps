# frozen_string_literal: true

module SampleApp32
  module Visits
    def self.validate(input, old)
      Validation.enum!(input[:kind], ['survey', 'casual'], 'visit kind')
      Validation.enum!(input[:season], Validation::SEASONS, 'season label')
      Validation.date!(input[:date])
      interval!(input)
      scope!(input)
      return unless old

      effort = DB[:effort_records][visit_id: old[:id]]
      raise MK::Conflict, 'Recorded effort exceeds the proposed visit interval.' if effort && effort[:active_minutes] > input[:end_minute] - input[:start_minute]

      Catalog.rows(:encounters, visit_id: old[:id]).each { |e| within!(e[:occurred_minute], input) }
    end

    def self.interval!(input)
      Catalog.integer!(input[:start_minute], 0, 1439, 'Visit start')
      Catalog.integer!(input[:end_minute], input[:start_minute] + 1, 1440, 'Visit end')
      raise MK::BadRequest, 'A visit is limited to 720 minutes; split longer visits.' if input[:end_minute] - input[:start_minute] > 720
    end

    def self.scope!(input)
      location_scope!(input)
      if input[:kind] == 'casual'
        raise MK::BadRequest, 'A casual visit has no standardized protocol.' if input[:protocol_id]
      else
        protocol_scope!(input)
      end
    end

    def self.location_scope!(input)
      if input[:site_id] && !input[:route_id]
        Validation.same_project!(Catalog.find(:sites, input[:site_id]), input[:project_id])
      elsif input[:route_id] && !input[:site_id]
        Validation.same_project!(Catalog.find(:route_definitions, input[:route_id]), input[:project_id])
      else
        raise MK::BadRequest, 'Choose exactly one fixed site or route.'
      end
    end

    def self.protocol_scope!(input)
      protocol = Catalog.find(:survey_protocols, input[:protocol_id])
      Validation.same_project!(protocol, input[:project_id])
      method = input[:route_id] ? 'route' : 'fixed'
      raise MK::Conflict, 'The visit location must match the protocol method.' unless protocol[:survey_method] == method
    end

    def self.locations(input)
      ids = input[:site_id] ? [input[:site_id]] : Validation.ids(Catalog.find(:route_definitions, input[:route_id])[:site_ids], 2, 12)
      JSON.generate(Output.json(ids.map { |id| Catalog.find(:sites, id) }))
    end

    def self.within!(minute, visit)
      Catalog.integer!(minute, visit[:start_minute], visit[:end_minute] - 1, 'Encounter time within this visit')
    end

    def self.effort!(input)
      visit = Catalog.find(:visits, input[:visit_id])
      Catalog.integer!(input[:active_minutes], 1, visit[:end_minute] - visit[:start_minute], 'Active survey minutes')
      Catalog.integer!(input[:observer_count], 1, 20, 'Observer count')
      Catalog.integer!(input[:distance_m], 0, 100_000, 'Distance in meters')
      Validation.enum!(input[:weather], ['clear', 'overcast', 'rain'], 'weather')
      coverage!(input, visit)
      raise MK::Conflict, 'A fixed-site visit has zero route distance.' if visit[:site_id] && input[:distance_m].positive?
    end

    def self.coverage!(input, visit)
      covered = Validation.ids(input[:covered_sites], 1, 12)
      locations = JSON.parse(visit[:location_manifest]).map { |site| site['id'] }
      raise MK::Conflict, 'Surveyed sites must belong to this visit’s preserved locations.' unless (covered - locations).empty?

      records = Catalog.rows(:encounters, visit_id: visit[:id])
      raise MK::Conflict, 'Surveyed coverage must include the visit’s existing encounter sites.' unless records.all? { |row| covered.include?(row[:site_id]) }
    end

    def self.encounter!(input)
      visit = Catalog.find(:visits, input[:visit_id])
      within!(input[:occurred_minute], visit)
      sites = JSON.parse(visit[:location_manifest]).map { |site| site['id'] }
      raise MK::Conflict, 'Choose a site from the visit’s preserved locations.' unless sites.include?(input[:site_id])

      effort = DB[:effort_records][visit_id: visit[:id]]
      raise MK::Conflict, 'This site was not recorded in the survey effort coverage.' if effort && !Validation.ids(effort[:covered_sites], 1, 12).include?(input[:site_id])

      Catalog.integer!(input[:count], 0, 100_000, 'Observed count') unless input[:count].nil?
    end
  end
end
