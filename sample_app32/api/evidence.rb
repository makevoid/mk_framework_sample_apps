# frozen_string_literal: true

require 'digest'
module SampleApp32
  module Evidence
    def self.bundle(encounter)
      visit = Catalog.find(:visits, encounter[:visit_id])
      { encounter: encounter, visit: visit.slice(:id, :date, :start_minute, :end_minute, :notes, :location_manifest),
        photos: Catalog.rows(:photos, encounter_id: encounter[:id]) }
    end

    def self.fingerprint(encounter)
      Digest::SHA256.hexdigest(JSON.generate(Output.json(bundle(encounter))))
    end

    def self.state(encounter)
      decision = DB[:review_decisions].where(encounter_id: encounter[:id]).order(:id).last
      stale = decision && decision[:evidence_fingerprint] != fingerprint(encounter)
      proposal = decision && decision[:proposal_id] && Catalog.find(:identification_proposals, decision[:proposal_id])
      taxon = decision && !stale && decision[:outcome] == 'accept' ? Catalog.find(:taxon_labels, proposal[:taxon_id]) : nil
      { fingerprint: fingerprint(encounter), decision: decision, stale: stale == true, taxon: taxon,
        proposals: Catalog.rows(:identification_proposals, encounter_id: encounter[:id]),
        decisions: Catalog.rows(:review_decisions, encounter_id: encounter[:id]), photos: Catalog.rows(:photos, encounter_id: encounter[:id]) }
    end
  end
end
