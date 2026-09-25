# frozen_string_literal: true

module SampleApp22
  module Workflow
    def self.assign_page(input)
      edition = find(:editions, input[:edition_id])
      Catalog.version!(edition, input)
      planning!(edition)
      slot = DB[:page_slots][edition_id: edition[:id], page_number: input[:page_number]] or raise MK::NotFound, 'Choose an existing page.'
      revision = find(:revisions, input[:revision_id])
      story = find(:stories, revision[:story_id])
      raise MK::Conflict, 'This story belongs to a different issue.' unless story[:edition_id] == edition[:id]

      ready!(revision)
      change(:page_slots, slot, revision_id: revision[:id])
      change(:editions, edition, {})
    end

    def self.clear_page(input)
      slot = find(:page_slots, input[:id])
      edition = find(:editions, slot[:edition_id])
      Catalog.version!(edition, input)
      planning!(edition)
      raise MK::Conflict, 'This page is already empty.' unless slot[:revision_id]

      change(:page_slots, slot, revision_id: nil)
      change(:editions, edition, {})
    end

    def self.claim_sources(claim)
      DB[:claim_sources].where(claim_id: claim[:id]).order(:source_id).all.map { |link| find(:sources, link[:source_id]) }
    end

    def self.freeze_claim(claim)
      claim.merge(sources: claim_sources(claim), finding: DB[:findings].where(claim_id: claim[:id]).order(:id).last)
    end

    def self.freeze_media(asset)
      asset.merge(permission: DB[:permissions].where(media_asset_id: asset[:id]).order(:id).last)
    end

    def self.freeze_story(revision)
      story = find(:stories, revision[:story_id])
      { story: story, revision: revision, section: find(:sections, story[:section_id]),
        claims: DB[:claims].where(revision_id: revision[:id]).order(:id).all.map { |claim| freeze_claim(claim) },
        media: DB[:media_assets].where(revision_id: revision[:id]).order(:id).all.map { |asset| freeze_media(asset) } }
    end

    def self.snapshot(edition, pages)
      number = (DB[:snapshots].where(edition_id: edition[:id]).max(:number) || 0) + 1
      manifest = Output.json({ edition: edition, pages: pages })
      insert(:snapshots, edition_id: edition[:id], number: number, manifest: JSON.generate(manifest))
    end

    def self.publish(input)
      edition = find(:editions, input[:id])
      Catalog.version!(edition, input)
      planning!(edition)
      pages = DB[:page_slots].where(edition_id: edition[:id]).order(:page_number).all.map do |slot|
        raise MK::Conflict, "Page #{slot[:page_number]} needs an approved story." unless slot[:revision_id]

        revision = find(:revisions, slot[:revision_id])
        ready!(revision)
        freeze_story(revision).merge(page_number: slot[:page_number])
      end
      raise MK::Conflict, 'The issue has an incomplete flatplan.' unless pages.length == edition[:page_count]

      result = snapshot(edition, pages)
      change(:editions, edition, status: 'published')
      result
    end

    def self.begin_correction(input)
      original = find(:snapshots, input[:id])
      manifest = JSON.parse(original[:manifest])
      page = manifest['pages'].find { |item| item['story']['id'] == input[:story_id] }
      raise MK::Conflict, 'This story is not in the selected publication.' unless page
      raise MK::Conflict, 'Complete the existing correction for this story first.' if DB[:corrections].where(story_id: input[:story_id], published_snapshot_id: nil).any?

      previous = latest(input[:story_id])
      Catalog.version!(previous, input)
      revision = copy_revision(previous, input)
      insert(:corrections, snapshot_id: original[:id], story_id: input[:story_id], revision_id: revision[:id], reason: input[:reason])
    end

    def self.publish_correction(input)
      correction = find(:corrections, input[:id])
      raise MK::Conflict, 'This correction is already published.' if correction[:published_snapshot_id]

      original = find(:snapshots, correction[:snapshot_id])
      edition = find(:editions, original[:edition_id])
      Catalog.version!(edition, input)
      revision = find(:revisions, correction[:revision_id])
      ready!(revision)
      current = DB[:snapshots].where(edition_id: edition[:id]).order(:number).last
      pages = corrected_pages(current, correction, revision, original)
      result = snapshot(edition, pages)
      change(:corrections, correction, published_snapshot_id: result[:id])
      change(:editions, edition, {})
      result
    end

    def self.corrected_pages(current, correction, revision, original)
      JSON.parse(current[:manifest])['pages'].map do |page|
        if page['story']['id'] == correction[:story_id]
          Output.json(freeze_story(revision).merge(page_number: page['page_number'], correction_reason: correction[:reason], original_snapshot_id: original[:id]))
        else
          page
        end
      end
    end
  end
end
