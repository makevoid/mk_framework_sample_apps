# frozen_string_literal: true

module SampleApp32
  module Actions
    INPUT = { action: String, id: Integer, version: Integer, project_version: Integer, evidence_fingerprint: String, outcome: String, proposal_id: [Integer, NilClass],
              reviewer: String,
              rationale: String, members: String, canonical_encounter_id: Integer, reason: String, protocol_id: Integer, year: Integer, season: String, title: String }.freeze
    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      Catalog.transaction do
        result = case input[:action]
                 when 'decide' then Identifications.decide(input)
                 when 'combine' then Duplicates.combine(input)
                 when 'reverse' then Duplicates.reverse(input)
                 when 'summarize' then Summaries.preserve(input)
                 else raise MK::BadRequest, 'Choose decide, combine, reverse or summarize.'
                 end
        { record: result }
      end
    end
  end
end
