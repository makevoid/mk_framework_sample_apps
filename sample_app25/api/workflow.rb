# frozen_string_literal: true

module SampleApp25
  module Workflow
    INPUT = { action: String, id: Integer, tree_id: Integer, person_id: Integer, parent_id: Integer, child_id: Integer,
              source_id: Integer, target_id: Integer, claim_id: Integer, excerpt_id: Integer, event_id: Integer,
              kind: String, argument: String, text: String, notes: String, role: String, reason: String, stance: String,
              decision: String, reviewer: String, fingerprint: String, title: String }.freeze
    ACTIONS = [:add_name, :participate, :claim, :attach_evidence, :review, :propose_merge, :merge, :undo_merge, :snapshot].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a Kinship research action.' unless ACTIONS.include?(action)

      Catalog.transaction { { record: public_send(action, input) } }
    end

    def self.add_name(input)
      Catalog.find(:people, input[:person_id])
      record = Name.create(input.slice(:person_id, :text, :kind, :notes)).values
      Identity.touch([input[:person_id]])
      record
    end

    def self.participate(input)
      event = Catalog.find(:events, input[:event_id])
      Evidence.same_tree!(event[:tree_id], input[:person_id])
      record = Participation.create(input.slice(:person_id, :event_id, :role, :notes)).values
      Identity.touch([input[:person_id]])
      record
    end

    def self.claim(input)
      Evidence.same_tree!(input[:tree_id], input[:parent_id], input[:child_id])
      raise MK::BadRequest, 'Choose distinct parent and child records.' if input[:parent_id] == input[:child_id]

      record = RelationshipClaim.create(input.slice(:tree_id, :parent_id, :child_id, :argument).merge(kind: 'parent')).values
      Identity.touch([input[:parent_id], input[:child_id]])
      record
    end

    def self.attach_evidence(input)
      claim = Catalog.find(:relationship_claims, input[:claim_id])
      raise MK::Conflict, 'Reviewed claims retain their evidence. Propose a new claim to develop another reading.' unless claim[:status] == 'proposed'

      excerpt = Catalog.find(:excerpts, input[:excerpt_id])
      source = Catalog.find(:sources, excerpt[:source_id])
      raise MK::BadRequest, 'The excerpt belongs to another research tree.' unless source[:tree_id] == claim[:tree_id]
      raise MK::BadRequest, 'Choose supports or contradicts.' unless ['supports', 'contradicts'].include?(input[:stance])

      record = ClaimEvidence.create(input.slice(:claim_id, :excerpt_id, :stance, :notes)).values
      Identity.touch([claim[:parent_id], claim[:child_id]])
      record
    end

    def self.review(input)
      claim = Catalog.find(:relationship_claims, input[:id])
      raise MK::Conflict, 'This claim has already been reviewed. Create a new claim to reconsider it.' unless claim[:status] == 'proposed'
      raise MK::BadRequest, 'Choose accepted or rejected.' unless ['accepted', 'rejected'].include?(input[:decision])

      data = Evidence.bundle(claim[:id])
      raise MK::Conflict, 'The displayed evidence changed. Reload it before reviewing.' unless input[:fingerprint] == Evidence.fingerprint(data)

      acceptable!(claim, data) if input[:decision] == 'accepted'
      record_review(input, claim, data)
    end

    def self.record_review(input, claim, data)
      record = ReviewDecision.create(input.slice(:decision, :reviewer, :notes, :fingerprint).merge(claim_id: claim[:id], evidence: JSON.generate(Output.json(data)))).values
      RelationshipClaim[claim[:id]].update(status: input[:decision], version: claim[:version] + 1)
      Identity.touch([claim[:parent_id], claim[:child_id]])
      record
    end

    def self.acceptable!(claim, data)
      support = data[:evidence].any? { |entry| entry[:link][:stance] == 'supports' }
      raise MK::Conflict, 'Attach at least one supporting source excerpt before accepting a claim.' unless support

      Ancestry.graph(claim[:tree_id], extra: claim)
      raise MK::Conflict, 'The stated birth bounds place the parent entirely after the child. Revisit the dates.' if Ancestry.date_reasoning(claim)[:contradictory]
    end

    def self.propose_merge(input) = Identity.propose(input)
    def self.merge(input) = Identity.merge(input)
    def self.undo_merge(input) = Identity.undo(input)

    def self.snapshot(input)
      data = Atlas.record(input[:tree_id])
      raise MK::Conflict, 'The research changed. Reload before preserving this tree.' unless input[:fingerprint] == Evidence.fingerprint(data)

      TreeSnapshot.create(input.slice(:tree_id, :title, :notes).merge(manifest: JSON.generate(Output.json(data)))).values
    end
  end
end
