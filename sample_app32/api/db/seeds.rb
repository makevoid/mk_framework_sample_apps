# frozen_string_literal: true

require_relative '../app'
module SampleApp32
  DEMO_TAXA = [['European nightjar', 'birds', 'nightjar'], ['Tawny owl', 'birds', 'tawny-owl'], ['Barn owl', 'birds', 'barn-owl'],
               ['Reed warbler', 'birds', 'reed-warbler'], ['Red fox', 'mammals', 'fox'], ['Roe deer', 'mammals', 'deer']].freeze
  module Seeds
    def self.run
      return unless Project.empty?

      Catalog.transaction do
        project = Project.create(name: 'Marshlight field group',
                                 description: 'Fictional local sites and repeat visits. Generated illustrations are not observation evidence.')
        sites = create_sites(project.id)
        protocols = create_protocols(project.id)
        route = RouteDefinition.create(project_id: project.id, name: 'The reedwater loop', site_ids: JSON.generate([sites[0].id, sites[2].id, sites[3].id]),
                                       description: 'A local route with explicit surveyed-site coverage.')
        taxa = create_taxa(project.id)
        visits = create_visits(project.id, sites, protocols, route)
        create_encounters(visits, sites, taxa)
        preserve(project.id, protocols[0].id, 'spring', 'Spring / the first field summary')
        preserve(project.id, protocols[0].id, 'summer', 'Summer / a shorter return')
      end
    end

    def self.create_sites(project_id)
      [['Reedwater pool', 'marsh', 35, 53], ['The owl glade', 'woodland', 75, 23], ['Sedge meadow', 'meadow', 56, 72],
       ['Stillwater shore', 'lakeside', 20, 78], ['Birch edge', 'woodland', 52, 26], ['The old hedgerow', 'meadow', 80, 67]].map do |name, habitat, x, y|
        Site.create(project_id: project_id, name: name, habitat: habitat, x: x, y: y, description: 'An invented local study site. Map coordinates are fictional.')
      end
    end

    def self.create_protocols(project_id)
      [SurveyProtocol.create(project_id: project_id, name: 'Dawn watch / fixed point', survey_method: 'fixed', target_group: 'birds',
                             description: 'A repeatable fixed-point bird watch with explicit active minutes and observer count.'),
       SurveyProtocol.create(project_id: project_id, name: 'Reedwater transect', survey_method: 'route', target_group: 'all',
                             description: 'A walking route. Record actual distance and the sites covered; do not assume the whole route was completed.')]
    end

    def self.create_taxa(project_id)
      DEMO_TAXA.map do |name, group, asset|
        TaxonLabel.create(project_id: project_id, common_name: name, latin_name: '', group: group, asset_key: asset,
                          notes: 'Manually maintained demo label. No automated identification.')
      end
    end

    def self.visit(project_id, attributes)
      input = { project_id: project_id, kind: 'survey', start_minute: 330, end_minute: 390, notes: 'A fictional repeat visit, entered by the field group.' }.merge(attributes)
      Visit.create(input.merge(location_manifest: Visits.locations(input)))
    end

    def self.effort(visit, minutes, observers, covered, distance = 0)
      EffortRecord.create(visit_id: visit.id, active_minutes: minutes, observer_count: observers, distance_m: distance,
                          covered_sites: JSON.generate(covered), weather: 'overcast', notes: 'Active observation time excludes the walk to the start.')
    end

    def self.create_visits(project_id, sites, protocols, route)
      first = visit(project_id, title: 'First light at Reedwater', date: '2026-04-18', season: 'spring', protocol_id: protocols[0].id, site_id: sites[0].id)
      effort(first, 30, 2, [sites[0].id])
      repeat = visit(project_id, title: 'A week later, the same place', date: '2026-04-25', season: 'spring', protocol_id: protocols[0].id, site_id: sites[0].id)
      effort(repeat, 45, 1, [sites[0].id])
      summer = visit(project_id, title: 'The summer return', date: '2026-07-12', season: 'summer', protocol_id: protocols[0].id, site_id: sites[0].id)
      effort(summer, 20, 2, [sites[0].id])
      [first, repeat, summer] + other_visits(project_id, sites, protocols, route)
    end

    def self.other_visits(project_id, sites, protocols, route)
      walking = visit(project_id, title: 'Half of the reedwater loop', date: '2026-04-20', season: 'spring', protocol_id: protocols[1].id, route_id: route.id)
      effort(walking, 40, 1, [sites[0].id, sites[2].id], 500)
      casual = visit(project_id, title: 'A chance sighting by the glade', date: '2026-04-22', season: 'spring', kind: 'casual', site_id: sites[1].id, start_minute: 1080,
                                 end_minute: 1100)
      [walking, casual]
    end

    def self.record(visit, site, title, count, asset)
      encounter = Encounter.create(visit_id: visit.id, site_id: site.id, title: title, occurred_minute: visit.start_minute + 10, count: count,
                                   notes: 'Fictional field note. The accompanying generated image is illustrative and does not establish an identification.')
      Photo.create(encounter_id: encounter.id, caption: 'Generated demo illustration, not a field photograph.', source_type: 'generated', asset_key: asset,
                   content_type: 'image/webp')
      encounter
    end

    def self.propose(encounter, taxon, rationale, accepted: false)
      proposal = IdentificationProposal.create(encounter_id: encounter.id, taxon_id: taxon.id, confidence: 'possible', rationale: rationale)
      if accepted
        ReviewDecision.create(encounter_id: encounter.id, proposal_id: proposal.id, outcome: 'accept', reviewer: 'Mara / fictional reviewer',
                              rationale: 'Accepted for this fictional demonstration after comparing the recorded notes.',
                              evidence_fingerprint: Evidence.fingerprint(encounter.values))
      end
      proposal
    end

    def self.create_encounters(visits, sites, taxa)
      first = record(visits[0], sites[0], 'Two silhouettes over the reeds', 2, 'nightjar-flight')
      propose(first, taxa[0], 'The first observer suggests nightjar; the silhouette alone remains uncertain.')
      propose(first, taxa[1], 'A second observer suggests tawny owl as an alternative to consider.')
      duplicate = record(visits[0], sites[0], 'A second report of the same pair', 2, 'nightjar')
      propose(duplicate, taxa[0], 'A separate source report, possibly describing the same encounter.', accepted: true)
      warbler = record(visits[0], sites[0], 'Three birds in the reed stems', 3, 'reed-warbler')
      propose(warbler, taxa[3], 'The recorded notes support the maintained warbler label in this fictional demo.', accepted: true)
      record(visits[0], sites[0], 'Movement, but no recorded count', nil, 'reed-detail')
      later_encounters(visits, sites, taxa)
    end

    def self.later_encounters(visits, sites, taxa)
      repeat = record(visits[1], sites[0], 'One bird over the pool', 1, 'nightjar')
      propose(repeat, taxa[0], 'A later repeat-visit record, independent of the first visit.', accepted: true)
      summer = record(visits[2], sites[0], 'A brief summer pass', 1, 'nightjar-flight')
      propose(summer, taxa[0], 'A fictional summer identification.', accepted: true)
      unknown = record(visits[2], sites[0], 'Heard in the reeds; tally not recorded', nil, 'reed-warbler')
      propose(unknown, taxa[3], 'The label is accepted in the demo, while the unrecorded count stays unknown.', accepted: true)
      fox = record(visits[3], sites[2], 'A fox beside the sedge path', 1, 'fox')
      propose(fox, taxa[4], 'A route observation under a different protocol.', accepted: true)
      owl = record(visits[4], sites[1], 'An unexpected evening visitor', 1, 'barn-owl')
      propose(owl, taxa[2], 'A casual record, excluded from standardized survey totals.', accepted: true)
    end

    def self.preserve(project_id, protocol_id, season, title)
      Summaries.preserve(id: project_id, version: Project[project_id].version, protocol_id: protocol_id, year: 2026, season: season, title: title)
    end
  end
end
