# frozen_string_literal: true

module SampleApp32
  module Identifications
    def self.proposal!(input)
      encounter = Catalog.find(:encounters, input[:encounter_id])
      visit = Catalog.find(:visits, encounter[:visit_id])
      taxon = Catalog.find(:taxon_labels, input[:taxon_id])
      Validation.same_project!(taxon, visit[:project_id])
      Validation.enum!(input[:confidence], ['possible', 'likely'], 'candidate confidence')
      return unless visit[:protocol_id]

      protocol = Catalog.find(:survey_protocols, visit[:protocol_id])
      raise MK::Conflict, 'This taxon is outside the protocol’s target group.' unless [taxon[:group], 'all'].include?(protocol[:target_group])
    end

    def self.decide(input)
      encounter = Catalog.find(:encounters, input[:id])
      Catalog.version!(encounter, input)
      project = Catalog.find(:projects, Catalog.project_id(:encounters, encounter))
      Catalog.version!(project, version: input[:project_version])
      current = Evidence.fingerprint(encounter)
      raise MK::Conflict, 'The evidence changed. Review the current photographs and field note.' unless input[:evidence_fingerprint] == current

      Validation.enum!(input[:outcome], ['accept', 'unresolved'], 'review outcome')
      proposal = accepted_proposal(input, encounter)
      decision = ReviewDecision.create(encounter_id: encounter[:id], proposal_id: proposal&.fetch(:id), outcome: input[:outcome],
                                       reviewer: input[:reviewer], rationale: input[:rationale], evidence_fingerprint: current).values
      Catalog.touch(Catalog.project_id(:encounters, encounter))
      decision
    end

    def self.accepted_proposal(input, encounter)
      return nil if input[:outcome] == 'unresolved'

      proposal = Catalog.find(:identification_proposals, input[:proposal_id])
      raise MK::Conflict, 'Choose an identification proposed for this encounter.' unless proposal[:encounter_id] == encounter[:id]

      proposal
    end
  end
end
