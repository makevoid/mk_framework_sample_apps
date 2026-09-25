# frozen_string_literal: true

require 'time'
module SampleApp25
  module Identity
    def self.resolve(id, redirect: nil)
      seen = []
      loop do
        raise MK::Conflict, 'Identity links cannot be cyclic.' if seen.include?(id)

        seen << id
        person = Catalog.find(:people, id)
        target = redirect && redirect[0] == id ? redirect[1] : person[:merged_into_id]
        return id unless target

        id = target
      end
    end

    def self.members(ids)
      return [] if ids.empty?

      roots = ids.map { |id| resolve(id) }.uniq
      tree_ids = DB[:people].where(id: ids).select_map(:tree_id)
      DB[:people].where(tree_id: tree_ids).select_map(:id).select { |id| roots.include?(resolve(id)) }.sort
    end

    def self.touch(ids)
      grouped = members(ids)
      DB[:people].where(id: grouped).update(dependency_version: Sequel[:dependency_version] + 1) unless grouped.empty?
    end

    def self.dependencies(ids)
      members(ids).to_h { |id| [id.to_s, Catalog.find(:people, id)[:dependency_version]] }
    end

    def self.propose(input)
      Evidence.same_tree!(input[:tree_id], input[:source_id], input[:target_id])
      source = Catalog.find(:people, input[:source_id])
      target = Catalog.find(:people, input[:target_id])
      raise MK::Conflict, 'Choose two distinct unmerged identities.' if source[:id] == target[:id] || source[:merged_into_id] || target[:merged_into_id]

      IdentityMergeProposal.create(input.slice(:tree_id, :source_id, :target_id, :reason).merge(
                                     source_version: source[:dependency_version], target_version: target[:dependency_version]
                                   )).values
    end

    def self.merge(input)
      proposal = Catalog.find(:identity_merge_proposals, input[:id])
      source = Catalog.find(:people, proposal[:source_id])
      target = Catalog.find(:people, proposal[:target_id])
      mergeable!(proposal, source, target)
      Ancestry.graph(proposal[:tree_id], redirect: [source[:id], target[:id]])
      record_merge(input, proposal, source, target)
    end

    def self.record_merge(input, proposal, source, target)
      before = DB[:people].where(id: members([source[:id], target[:id]])).order(:id).all
      Person[source[:id]].update(merged_into_id: target[:id], version: source[:version] + 1)
      touch([source[:id], target[:id]])
      IdentityMergeProposal[proposal[:id]].update(status: 'merged')
      MergeEvent.create(proposal_id: proposal[:id], reviewer: input[:reviewer], notes: input[:notes],
                        before_state: JSON.generate(Output.json(before)), dependencies: JSON.generate(dependencies([target[:id]]))).values
    end

    def self.mergeable!(proposal, source, target)
      valid = proposal[:status] == 'proposed' && !source[:merged_into_id] && !target[:merged_into_id]
      valid &&= source[:dependency_version] == proposal[:source_version] && target[:dependency_version] == proposal[:target_version]
      raise MK::Conflict, 'Identity research changed. Create a fresh merge proposal from the current records.' unless valid
    end

    def self.undoable!(input, event, proposal, source)
      valid = event[:undone_at].nil? && source[:merged_into_id] == proposal[:target_id]
      valid &&= JSON.parse(event[:dependencies]) == dependencies([proposal[:source_id], proposal[:target_id]])
      raise MK::Conflict, 'Later dependent research prevents a safe undo. Preserve this merge and record a new interpretation.' unless valid
      raise MK::BadRequest, 'Explain the identity correction.' if input[:reason].to_s.strip.empty?
    end

    def self.undo(input)
      event = Catalog.find(:merge_events, input[:id])
      proposal = Catalog.find(:identity_merge_proposals, event[:proposal_id])
      source = Catalog.find(:people, proposal[:source_id])
      undoable!(input, event, proposal, source)

      Person[source[:id]].update(merged_into_id: nil, version: source[:version] + 1)
      touch([source[:id], proposal[:target_id]])
      IdentityMergeProposal[proposal[:id]].update(status: 'undone')
      MergeEvent[event[:id]].update(undone_at: Time.now.utc, undo_reason: input[:reason]).values
    end
  end
end
