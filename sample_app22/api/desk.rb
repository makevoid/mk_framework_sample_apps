# frozen_string_literal: true

module SampleApp22
  module Desk
    def self.overview(request)
      edition_id = request.input.integer(:edition_id, default: 0, min: 0)
      editions = DB[:editions].order(Sequel.desc(:id)).limit(100).all
      edition = edition_id.positive? ? Catalog.find(:editions, edition_id) : editions.first
      context = { editions: editions, edition: edition, sections: DB[:sections].order(:name).all }
      edition ? context.merge(issue_content(edition)) : context
    end

    def self.issue_content(edition)
      { stories: DB[:stories].where(edition_id: edition[:id]).order(:id).all.map { |story| summary(story) },
        slots: slots(edition), pitches: DB[:pitches].where(edition_id: edition[:id]).order(Sequel.desc(:id)).all,
        snapshots: DB[:snapshots].where(edition_id: edition[:id]).select(:id, :number, :created_at).order(Sequel.desc(:number)).all,
        activity: DB[:audit_events].order(Sequel.desc(:id)).limit(12).all }
    end

    def self.slots(edition)
      DB[:page_slots].where(edition_id: edition[:id]).order(:page_number).all.map do |slot|
        slot.merge(content: slot[:revision_id] ? Workflow.freeze_story(Catalog.find(:revisions, slot[:revision_id])) : nil)
      end
    end

    def self.summary(story)
      revision = Workflow.latest(story[:id])
      story.merge(revision: revision, blockers: Workflow.blockers(revision),
                  section: Catalog.find(:sections, story[:section_id]), media: DB[:media_assets].where(revision_id: revision[:id]).first)
    end

    def self.claim_details(revision)
      DB[:claims].where(revision_id: revision[:id]).order(:id).all.map do |claim|
        claim.merge(state: Workflow.claim_state(claim), sources: Workflow.claim_sources(claim),
                    findings: DB[:findings].where(claim_id: claim[:id]).order(Sequel.desc(:id)).all)
      end
    end

    def self.media_details(revision)
      DB[:media_assets].where(revision_id: revision[:id]).order(:id).all.map do |asset|
        asset.merge(permissions: DB[:permissions].where(media_asset_id: asset[:id]).order(Sequel.desc(:id)).all)
      end
    end

    def self.story_context(story)
      { story: story, edition: Catalog.find(:editions, story[:edition_id]), section: Catalog.find(:sections, story[:section_id]),
        revisions: DB[:revisions].where(story_id: story[:id]).order(Sequel.desc(:number)).all,
        correction: DB[:corrections].where(story_id: story[:id], published_snapshot_id: nil).first }
    end

    def self.dossier(id)
      story = Catalog.find(:stories, id)
      revision = Workflow.latest(story[:id])
      story_context(story).merge(revision: revision, claims: claim_details(revision), media: media_details(revision), blockers: Workflow.blockers(revision))
    end
  end
end
