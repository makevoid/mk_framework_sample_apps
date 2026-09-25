# frozen_string_literal: true

require 'json'
require 'digest'
module SampleApp25
  module Evidence
    def self.bundle(claim_id)
      claim = Catalog.find(:relationship_claims, claim_id)
      links = DB[:claim_evidence].where(claim_id: claim_id).order(:id).all
      { claim: claim.slice(:id, :parent_id, :child_id, :kind, :argument),
        parents: [Catalog.find(:people, claim[:parent_id]), Catalog.find(:people, claim[:child_id])].map do |person|
          person.slice(:id, :display_name, :birth_earliest, :birth_latest, :death_earliest, :death_latest, :merged_into_id)
        end,
        evidence: links.map do |link|
          excerpt = Catalog.find(:excerpts, link[:excerpt_id])
          { link: link, excerpt: excerpt, source: Catalog.find(:sources, excerpt[:source_id]) }
        end }
    end

    def self.fingerprint(data)
      Digest::SHA256.hexdigest(JSON.generate(Output.json(data)))
    end

    def self.state(claim)
      data = bundle(claim[:id])
      review = DB[:review_decisions][claim_id: claim[:id]]
      { bundle: data, fingerprint: fingerprint(data), review: review,
        stale: review && review[:fingerprint] != fingerprint(data), dates: Ancestry.date_reasoning(claim) }
    end

    def self.people_for_excerpts(ids)
      claims = DB[:relationship_claims].where(id: DB[:claim_evidence].where(excerpt_id: ids).select(:claim_id))
      claims.select_map([:parent_id, :child_id]).flatten.uniq
    end

    def self.same_tree!(tree_id, *person_ids)
      Catalog.find(:research_trees, tree_id)
      valid = person_ids.all? { |id| Catalog.find(:people, id)[:tree_id] == tree_id }
      raise MK::BadRequest, 'Choose people from the same research tree.' unless valid
    end
  end
end
