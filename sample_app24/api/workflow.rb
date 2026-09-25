# frozen_string_literal: true

module SampleApp24
  module Workflow
    INPUT = { action: String, id: Integer, version: Integer, site_id: Integer, context_id: Integer,
              upper_id: Integer, lower_id: Integer, left_id: Integer, right_id: Integer, parent_id: Integer,
              name: String, material: String, description: String, asset_key: String, caption: String, credit: String,
              notes: String, reason: String, reviewer: String, decision: String, target_type: String,
              x: Numeric, y: Numeric, depth: Numeric, title: String, narrative: String, fingerprint: String }.freeze
    ACTIONS = [:link, :propose_equivalence, :review_equivalence, :record_find, :relocate_find,
               :attach_photo, :interpret, :review_interpretation, :archive].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a Digsite action.' unless ACTIONS.include?(action)

      Catalog.transaction { { record: public_send(action, input) } }
    end

    def self.same_site!(site_id, *context_ids)
      Catalog.find(:sites, site_id)
      raise MK::BadRequest, 'Both contexts must belong to the selected site.' unless context_ids.all? { |id| Catalog.context_site(id) == site_id }
    end

    def self.link(input)
      same_site!(input[:site_id], input[:upper_id], input[:lower_id])
      FieldRecord.graph(input[:site_id], extra_link: input)
      Link.create(input.slice(:site_id, :upper_id, :lower_id, :notes)).values
    end

    def self.propose_equivalence(input)
      same_site!(input[:site_id], input[:left_id], input[:right_id])
      raise MK::BadRequest, 'Choose two different contexts.' if input[:left_id] == input[:right_id]

      EquivalenceProposal.create(input.slice(:site_id, :left_id, :right_id, :reason)).values
    end

    def self.review_values(input, type)
      raise MK::BadRequest, 'Choose accepted or rejected.' unless ['accepted', 'rejected'].include?(input[:decision])

      input.slice(:decision, :reviewer, :notes).merge(target_type: type, target_id: input[:id])
    end

    def self.review_equivalence(input)
      proposal = Catalog.find(:equivalence_proposals, input[:id])
      raise MK::Conflict, 'This proposal already has a decision.' unless proposal[:status] == 'pending'

      values = review_values(input, 'equivalence')
      FieldRecord.graph(proposal[:site_id], extra_equivalent: proposal) if input[:decision] == 'accepted'
      ReviewDecision.create(values)
      EquivalenceProposal[proposal[:id]].update(status: input[:decision]).values
    end

    def self.location(input, find_id)
      context = Catalog.find(:contexts, input[:context_id])
      Geometry.point_in_trench!(input, Catalog.find(:trenches, context[:trench_id]))
      FindLocation.create(input.slice(:context_id, :x, :y, :depth, :reason).merge(find_id: find_id)).values
    end

    def self.asset!(key)
      raise MK::BadRequest, 'Choose one of the local photographic plates.' unless Catalog::ASSETS.include?(key)
    end

    def self.record_find(input)
      same_site!(input[:site_id], input[:context_id])
      asset!(input[:asset_key])
      record = Find.create(input.slice(:site_id, :name, :material, :description, :asset_key))
      location(input, record.id)
      record.values
    end

    def self.relocate_find(input)
      record = Catalog.find(:finds, input[:id])
      Catalog.version!(record, input)
      same_site!(record[:site_id], input[:context_id])
      location(input, record[:id])
      Find[record[:id]].update(version: record[:version] + 1).values
    end

    def self.attach_photo(input)
      Catalog.find(:contexts, input[:context_id])
      asset!(input[:asset_key])
      Photograph.create(input.slice(:context_id, :asset_key, :caption, :credit)).values
    end

    def self.current_evidence!(input, site_id)
      data = FieldRecord.evidence(site_id)
      raise MK::Conflict, 'Field evidence changed. Reload and create a new interpretation of the current record.' unless FieldRecord.fingerprint(data) == input[:fingerprint]

      data
    end

    def self.interpret(input)
      data = current_evidence!(input, input[:site_id])
      raise MK::Conflict, 'Record at least one context before interpreting the site.' if data[:contexts].empty?

      if input[:parent_id]
        parent = Catalog.find(:interpretations, input[:parent_id])
        raise MK::BadRequest, 'The previous interpretation belongs to another site.' unless parent[:site_id] == input[:site_id]
      end
      Interpretation.create(input.slice(:site_id, :parent_id, :title, :narrative, :fingerprint).merge(evidence: JSON.generate(Output.json(data)))).values
    end

    def self.review_interpretation(input)
      record = Catalog.find(:interpretations, input[:id])
      values = review_values(input, 'interpretation')
      current_evidence!({ fingerprint: record[:fingerprint] }, record[:site_id]) if input[:decision] == 'accepted'
      ReviewDecision.create(values).values
    end

    def self.archive(input)
      record = Catalog.find(:interpretations, input[:id])
      current_evidence!({ fingerprint: record[:fingerprint] }, record[:site_id])
      decision = DB[:review_decisions][target_type: 'interpretation', target_id: record[:id]]
      raise MK::Conflict, 'Accept this interpretation in review before archiving.' unless decision && decision[:decision] == 'accepted'

      manifest = { interpretation: record, review: decision, evidence: JSON.parse(record[:evidence]), graph: FieldRecord.graph(record[:site_id]) }
      ArchiveSnapshot.create(interpretation_id: record[:id], manifest: JSON.generate(Output.json(manifest))).values
    end
  end
end
