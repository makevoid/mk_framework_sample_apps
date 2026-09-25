# frozen_string_literal: true

module SampleApp22
  module Workflow
    def self.commission(input)
      pitch = find(:pitches, input[:id])
      Catalog.version!(pitch, input)
      planning!(find(:editions, pitch[:edition_id]))
      raise MK::Conflict, 'This pitch is already commissioned.' unless pitch[:status] == 'proposed'

      story = insert(:stories, edition_id: pitch[:edition_id], section_id: pitch[:section_id], pitch_id: pitch[:id], reporter: pitch[:reporter])
      insert(:revisions, story_id: story[:id], number: 1, title: pitch[:title], standfirst: pitch[:angle], body: input[:body].to_s.empty? ? pitch[:angle] : input[:body])
      change(:pitches, pitch, status: 'commissioned')
      story
    end

    def self.copy_revision(previous, input)
      revision = insert(:revisions, story_id: previous[:story_id], number: latest(previous[:story_id])[:number] + 1,
                                    title: input.fetch(:title, previous[:title]), standfirst: input.fetch(:standfirst, previous[:standfirst]),
                                    body: input.fetch(:body, previous[:body]))
      copy_claims(previous, revision)
      copy_media(previous, revision)
      revision
    end

    def self.copy_claims(previous, revision)
      DB[:claims].where(revision_id: previous[:id]).each do |old|
        claim = insert(:claims, revision_id: revision[:id], text: old[:text], mandatory: old[:mandatory])
        DB[:claim_sources].where(claim_id: old[:id]).each do |link|
          insert(:claim_sources, claim_id: claim[:id], source_id: link[:source_id])
        end
      end
    end

    def self.copy_media(previous, revision)
      DB[:media_assets].where(revision_id: previous[:id]).each do |old|
        insert(:media_assets, revision_id: revision[:id], name: old[:name], asset_key: old[:asset_key], credit: old[:credit])
      end
    end

    def self.revise(input)
      previous = find(:revisions, input[:id])
      Catalog.version!(previous, input)
      current!(previous)
      story = find(:stories, previous[:story_id])
      correction = DB[:corrections][revision_id: previous[:id], published_snapshot_id: nil]
      planning!(find(:editions, story[:edition_id])) unless correction
      revision = copy_revision(previous, input)
      change(:corrections, correction, revision_id: revision[:id]) if correction
      revision
    end

    def self.add_claim(input)
      revision = find(:revisions, input[:revision_id])
      Catalog.version!(revision, input)
      draft!(revision)
      claim = insert(:claims, revision_id: revision[:id], text: input[:text])
      change(:revisions, revision, {})
      claim
    end

    def self.edit_claim(input)
      claim = find(:claims, input[:id])
      Catalog.version!(claim, input)
      draft!(find(:revisions, claim[:revision_id]))
      change(:claims, claim, text: input[:text])
    end

    def self.link_source(input)
      claim = find(:claims, input[:id])
      Catalog.version!(claim, input)
      draft!(find(:revisions, claim[:revision_id]))
      find(:sources, input[:source_id])
      insert(:claim_sources, claim_id: claim[:id], source_id: input[:source_id])
      change(:claims, claim, {})
    end

    def self.unlink_source(input)
      claim = find(:claims, input[:id])
      Catalog.version!(claim, input)
      draft!(find(:revisions, claim[:revision_id]))
      count = DB[:claim_sources].where(claim_id: claim[:id], source_id: input[:source_id]).delete
      raise MK::NotFound, 'This source is not attached to the claim.' if count.zero?

      change(:claims, claim, {})
    end

    def self.add_media(input)
      revision = find(:revisions, input[:revision_id])
      Catalog.version!(revision, input)
      draft!(revision)
      media = insert(:media_assets, revision_id: revision[:id], name: input[:name], credit: input[:credit], asset_key: input[:asset_key])
      change(:revisions, revision, {})
      media
    end
  end
end
