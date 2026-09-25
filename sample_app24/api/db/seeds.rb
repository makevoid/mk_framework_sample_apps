# frozen_string_literal: true

require_relative '../app'
module SampleApp24
  module Seeds
    def self.run
      Catalog.transaction do
        return unless Site.empty?

        site = Site.create(name: 'Tell Aster', description: 'A fictional terrace settlement above a dry river. ' \
          'Season 06 explores a resurfaced courtyard and its disputed eastern extension. All dates and objects are illustrative.')
        west = Trench.create(site_id: site.id, name: 'A / Courtyard', x: 15, y: 12, width: 35, height: 38)
        east = Trench.create(site_id: site.id, name: 'B / East terrace', x: 58, y: 22, width: 25, height: 29)
        contexts = record_contexts(west, east)
        record_contacts(site, contexts)
        record_finds(site, contexts)
        record_interpretations(site)
      end
    end

    def self.record_contexts(west, east)
      contexts = [
        Context.create(trench_id: west.id, name: '100 · Windblown cover', kind: 'deposit',
                       description: 'Loose pale silt with scattered small sherds. The contact with the compact surface is distinct.',
                       dating: 'Later than the courtyard; no absolute date.'),
        Context.create(trench_id: west.id, name: '101 · Ochre courtyard', kind: 'structure',
                       description: 'Compact ochre surface, patched twice. A burnt band follows the western edge.', dating: 'Possibly late occupation; uncertain.'),
        Context.create(trench_id: west.id, name: '102 · Basal gravel', kind: 'natural',
                       description: 'Rounded gravel beneath the built surface. No cultural inclusions observed.', dating: 'Undated natural substrate.'),
        Context.create(trench_id: east.id, name: '201 · Eastern surface', kind: 'structure',
                       description: 'A similar compact surface, slightly lighter in colour. The unexcavated baulk hides its connection to context 101.',
                       dating: 'May be contemporary with 101; disputed.')
      ]
      contexts.each { |context| Catalog.revision(context.values, 'Season 06 opening record') }
    end

    def self.record_contacts(site, contexts)
      Workflow.link(site_id: site.id, upper_id: contexts[0].id, lower_id: contexts[1].id, notes: 'Continuous observed contact along the north section.')
      Workflow.link(site_id: site.id, upper_id: contexts[1].id, lower_id: contexts[2].id, notes: 'Surface directly overlies natural gravel.')
      Workflow.propose_equivalence(site_id: site.id, left_id: contexts[1].id, right_id: contexts[3].id,
                                   reason: 'Similar compaction and elevation, but the connecting baulk is not excavated.')
      Workflow.attach_photo(context_id: contexts[1].id, asset_key: 'section-wall', caption: 'Illustrative section through the courtyard deposits.',
                            credit: 'Generated fictional field plate / Sunburst')
    end

    def self.record_finds(site, contexts)
      Workflow.record_find(site_id: site.id, context_id: contexts[1].id, name: 'Rim sherd / F001', material: 'Fired clay',
                           description: 'A warm buff rim fragment with two incised lines. Recovered near the patched surface.',
                           asset_key: 'ceramic-fragment', x: 29, y: 28, depth: 0.8, reason: 'Initial recovery at the surface contact.')
      Workflow.record_find(site_id: site.id, context_id: contexts[0].id, name: 'Bronze pin / F002', material: 'Copper alloy',
                           description: 'Small bent pin with green corrosion. Its presence in loose cover may indicate redeposition.',
                           asset_key: 'bronze-pin', x: 38, y: 36, depth: 0.25, reason: 'Recorded in the loose cover deposit.')
    end

    def self.record_interpretations(site)
      fingerprint = FieldRecord.fingerprint(FieldRecord.evidence(site.id))
      Workflow.interpret(site_id: site.id, title: 'One courtyard, two exposures', fingerprint: fingerprint,
                         narrative: 'Contexts 101 and 201 may belong to one resurfacing episode. Similar textures support the reading, ' \
                           'but the unexcavated baulk leaves continuity unproven. The bronze pin may be residual.')
      Workflow.interpret(site_id: site.id, title: 'An independent eastern addition', fingerprint: fingerprint,
                         narrative: 'The eastern surface may be a later extension. Colour alone is weak evidence for contemporaneity; ' \
                           'a future baulk section could distinguish the two readings.')
    end
  end
end
