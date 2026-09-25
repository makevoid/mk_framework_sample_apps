# frozen_string_literal: true

require 'json'
require 'digest'
module SampleApp24
  module FieldRecord
    def self.rows(table, **scope)
      DB[table].where(scope).order(:id).all
    end

    def self.ids(records)
      records.map { |row| row[:id] }
    end

    def self.evidence(site_id)
      trenches = rows(:trenches, site_id: site_id)
      contexts = rows(:contexts, trench_id: ids(trenches))
      finds = rows(:finds, site_id: site_id)
      { site: Catalog.find(:sites, site_id), trenches: trenches, contexts: contexts,
        links: rows(:links, site_id: site_id), equivalents: rows(:equivalence_proposals, site_id: site_id, status: 'accepted'),
        finds: finds, locations: rows(:find_locations, find_id: ids(finds)), photographs: rows(:photographs, context_id: ids(contexts)) }
    end

    def self.fingerprint(evidence)
      Digest::SHA256.hexdigest(JSON.generate(Output.json(evidence)))
    end

    def self.graph(site_id, extra_link: nil, extra_equivalent: nil)
      data = evidence(site_id)
      Stratigraphy.analyze(data[:contexts], data[:links] + [extra_link].compact, data[:equivalents] + [extra_equivalent].compact)
    end

    def self.reviews(interpretations, proposals)
      DB[:review_decisions].where(Sequel.|(
                                    { target_type: 'interpretation', target_id: ids(interpretations) },
                                    { target_type: 'equivalence', target_id: ids(proposals) }
                                  )).order(:id).all
    end

    def self.history(data, id)
      interpretations = rows(:interpretations, site_id: id)
      proposals = rows(:equivalence_proposals, site_id: id)
      { revisions: rows(:context_revisions, context_id: ids(data[:contexts])), proposals: proposals,
        interpretations: interpretations, reviews: reviews(interpretations, proposals),
        snapshots: rows(:archive_snapshots, interpretation_id: ids(interpretations)) }
    end

    def self.workspace(request)
      sites = rows(:sites)
      id = request.input.integer(:site_id, default: sites.first&.fetch(:id) || 0, min: 0)
      return { sites: sites, site: nil } if id.zero?

      data = evidence(id)
      data.merge(history(data, id)).merge(sites: sites, graph: graph(id), fingerprint: fingerprint(data))
    end
  end
end
