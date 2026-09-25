# frozen_string_literal: true

module SampleApp25
  module Atlas
    def self.rows(table, **scope)
      DB[table].where(scope).order(:id).all
    end

    def self.ids(records) = records.map { |record| record[:id] }

    def self.record(tree_id)
      tree = Catalog.find(:research_trees, tree_id)
      people = rows(:people, tree_id: tree_id)
      sources = rows(:sources, tree_id: tree_id)
      events = rows(:events, tree_id: tree_id)
      claims = rows(:relationship_claims, tree_id: tree_id)
      proposals = rows(:identity_merge_proposals, tree_id: tree_id)
      { tree: tree, people: people, names: rows(:names, person_id: ids(people)), events: events,
        participations: rows(:participations, event_id: ids(events)), sources: sources,
        excerpts: rows(:excerpts, source_id: ids(sources)), claims: claims,
        claim_evidence: rows(:claim_evidence, claim_id: ids(claims)), reviews: rows(:review_decisions, claim_id: ids(claims)),
        proposals: proposals, merges: rows(:merge_events, proposal_id: ids(proposals)), graph: Ancestry.graph(tree_id) }
    end

    def self.workspace(request)
      trees = rows(:research_trees)
      tree_id = request.input.integer(:tree_id, default: trees.first&.fetch(:id) || 0, min: 0)
      return { trees: trees, tree: nil } if tree_id.zero?

      Catalog.transaction do
        data = record(tree_id)
        states = data[:claims].to_h { |claim| [claim[:id], Evidence.state(claim)] }
        data.merge(trees: trees, states: states, fingerprint: Evidence.fingerprint(data),
                   snapshots: rows(:tree_snapshots, tree_id: tree_id), identities: data[:people].to_h { |person| [person[:id], Identity.resolve(person[:id])] })
      end
    end
  end
end
