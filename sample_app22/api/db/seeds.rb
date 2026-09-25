# frozen_string_literal: true

require_relative '../app'
module SampleApp22
  module Seeds
    def self.run
      Catalog.transaction do
        return if Catalog::MODELS.values.any? { |model| model.count.positive? }

        fixtures = JSON.parse(File.read(File.join(__dir__, 'fixtures.json')), symbolize_names: true)
        edition = Edition.create(fixtures[:edition])
        1.upto(edition.page_count) { |number| PageSlot.create(edition_id: edition.id, page_number: number) }
        sections = fixtures[:sections].map { |values| Section.create(values) }
        fixtures[:stories].each { |values| make_story(edition, sections.fetch(values[:section] - 1), values) }
        proposed_pitches(edition, sections, fixtures[:pitches])
        Workflow.audit('Opened the reporting desk for issue 08', edition.id)
      end
    end

    def self.proposed_pitches(edition, sections, values)
      values.each { |attributes| make_pitch(edition, sections.fetch(attributes[:section] - 1), attributes) }
    end

    def self.make_pitch(edition, section, values)
      Pitch.create(edition_id: edition.id, section_id: section.id, title: values[:title],
                   reporter: values[:reporter], angle: values[:angle] || values[:standfirst])
    end

    def self.make_story(edition, section, values)
      pitch = make_pitch(edition, section, values)
      story = Workflow.commission(id: pitch.id, version: pitch.version, body: values[:body])
      revision = Workflow.latest(story[:id])
      values[:claims].each { |claim| make_claim(revision, claim, values[:ready]) }
      make_image(revision, values) if values[:image]
      return unless values[:ready]

      revision = Workflow.latest(story[:id])
      revision = Workflow.approve(id: revision[:id], version: revision[:version])
      return unless values[:page]

      Workflow.assign_page(edition_id: edition.id, version: edition.refresh.version,
                           revision_id: revision[:id], page_number: values[:page])
    end

    def self.make_claim(revision, values, ready)
      claim = Claim.create(revision_id: revision[:id], text: values[:text])
      values[:sources].each do |attributes|
        source = Source.create(attributes)
        ClaimSource.create(claim_id: claim.id, source_id: source.id)
      end
      return unless ready

      Workflow.review_claim(id: claim.id, version: claim.version, evidence: JSON.generate(Workflow.evidence(claim.id)), reviewer: 'Alex Chen', result: 'verified',
                            notes: 'Checked against the fictional reporting notebook.')
    end

    def self.make_image(revision, values)
      media = MediaAsset.create(revision_id: revision[:id], name: values[:title], asset_key: values[:image],
                                credit: 'Edition / generated illustrative photograph')
      return unless values[:ready]

      Workflow.record_permission(id: media.id, version: media.version, decision: 'cleared', reviewer: 'Alex Chen',
                                 notes: 'Local Sunburst illustration approved for this fictional issue.')
    end
  end
end
