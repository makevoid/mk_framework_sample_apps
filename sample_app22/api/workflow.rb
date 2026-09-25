# frozen_string_literal: true

require 'json'
module SampleApp22
  module Workflow
    INPUT = { action: String, id: Integer, version: Integer, edition_id: Integer, section_id: Integer,
              revision_id: Integer, source_id: Integer, page_number: Integer, title: String, standfirst: String,
              body: String, text: String, result: String, reviewer: String, notes: String, name: String,
              asset_key: String, credit: String, decision: String, reason: String, story_id: Integer, evidence: String }.freeze
    ACTIONS = [:commission, :revise, :add_claim, :edit_claim, :link_source, :unlink_source, :review_claim,
               :add_media, :record_permission, :approve, :assign_page, :clear_page, :publish,
               :begin_correction, :publish_correction].freeze

    def self.bounded(input)
      input.each do |key, value|
        next unless value.is_a?(String)

        limit = key == :body ? 50_000 : 5000
        raise MK::BadRequest, "#{key} is too long (maximum #{limit} characters)." if value.length > limit
      end
      input
    end

    def self.perform(request)
      input = bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a newsroom action.' unless ACTIONS.include?(action)

      Catalog.transaction do
        result = public_send(action, input)
        audit(action.to_s.tr('_', ' '), result[:id])
        { record: result, message: 'Saved to the newsroom record.' }
      end
    end

    def self.find(table, id) = Catalog.find(table, id)
    def self.insert(table, values) = Catalog::MODELS.fetch(table).create(values).values
    def self.audit(name, id) = insert(:audit_events, name: name, details: "Record ##{id}")

    def self.change(table, record, values)
      Catalog::MODELS.fetch(table)[record[:id]].set(values.merge(version: record[:version] + 1)).save.values
    end

    def self.latest(story_id)
      DB[:revisions].where(story_id: story_id).order(:number).last or raise MK::NotFound
    end

    def self.current!(revision)
      raise MK::Conflict, 'This is an older revision. Open the latest manuscript.' unless latest(revision[:story_id])[:id] == revision[:id]
    end

    def self.draft!(revision)
      current!(revision)
      raise MK::Conflict, 'This revision is approved. Create a new revision to change it.' unless revision[:status] == 'draft'
    end

    def self.planning!(edition)
      raise MK::Conflict, 'This issue is published. Use its correction workflow.' unless edition[:status] == 'planning'
    end

    def self.evidence(claim_id)
      DB[:claim_sources].where(claim_id: claim_id).order(:source_id).all.map do |link|
        source = find(:sources, link[:source_id])
        { 'id' => source[:id], 'version' => source[:version] }
      end
    end

    def self.claim_state(claim)
      finding = DB[:findings].where(claim_id: claim[:id]).order(:id).last
      return 'unreviewed' unless finding
      return 'stale' unless finding[:claim_version] == claim[:version] && JSON.parse(finding[:evidence]) == evidence(claim[:id])

      finding[:result]
    end

    def self.blockers(revision)
      reasons = []
      reasons << 'A newer manuscript revision exists.' unless latest(revision[:story_id])[:id] == revision[:id]
      claims = DB[:claims].where(revision_id: revision[:id], mandatory: true).all
      reasons << 'Add at least one factual claim and its evidence.' if claims.empty?
      claims.each do |claim|
        reasons << "Claim ##{claim[:id]} needs a current verified review." unless claim_state(claim) == 'verified'
      end
      reasons + media_blockers(revision)
    end

    def self.media_blockers(revision)
      reasons = []
      DB[:media_assets].where(revision_id: revision[:id]).each do |media|
        permission = DB[:permissions].where(media_asset_id: media[:id]).order(:id).last
        reasons << "Image ‘#{media[:name]}’ needs permission clearance." unless permission && permission[:decision] == 'cleared'
      end
      reasons
    end

    def self.ready!(revision)
      reasons = blockers(revision)
      reasons.unshift('The manuscript needs editorial approval.') unless revision[:status] == 'approved'
      raise MK::Conflict, reasons.join(' ') unless reasons.empty?
    end
  end
end
require_relative 'workflow/reporting'
require_relative 'workflow/review'
require_relative 'workflow/publication'
