# frozen_string_literal: true

module SampleApp22
  module Workflow
    def self.review_claim(input)
      claim = find(:claims, input[:id])
      Catalog.version!(claim, input)
      revision = find(:revisions, claim[:revision_id])
      current!(revision)
      # An approved revision can be reviewed again after a source changes.
      links = evidence(claim[:id])
      raise MK::Conflict, 'Attach at least one source before recording a review.' if links.empty?
      raise MK::Conflict, 'The source evidence changed. Reload before reviewing.' unless input[:evidence] == JSON.generate(links)

      finding = insert(:findings, claim_id: claim[:id], claim_version: claim[:version], evidence: JSON.generate(links),
                                  result: input[:result], reviewer: input[:reviewer], notes: input[:notes])
      change(:revisions, revision, {})
      finding
    end

    def self.record_permission(input)
      media = find(:media_assets, input[:id])
      Catalog.version!(media, input)
      revision = find(:revisions, media[:revision_id])
      current!(revision)
      permission = insert(:permissions, media_asset_id: media[:id], decision: input[:decision], reviewer: input[:reviewer], notes: input[:notes])
      change(:media_assets, media, {})
      change(:revisions, revision, {})
      permission
    end

    def self.approve(input)
      revision = find(:revisions, input[:id])
      Catalog.version!(revision, input)
      draft!(revision)
      reasons = blockers(revision)
      raise MK::Conflict, reasons.join(' ') unless reasons.empty?

      change(:revisions, revision, status: 'approved')
    end
  end
end
