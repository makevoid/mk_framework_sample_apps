# frozen_string_literal: true

module SampleApp5
  class DeliveriesCreateController < MK::Controller
    route do |r|
      attributes = r.input.permit(card_id: Integer)
      DB.transaction(mode: :immediate) do
        card = Card[attributes[:card_id]] or raise MK::NotFound, 'Job ticket not found'
        unless card.brief_ready && card.proof_ready && card.approved && card.blocker.strip.empty?
          raise MK::Conflict, 'Complete the brief, proof and approval checks and clear the blocker before delivery'
        end

        card.update(status: 'Done') unless card.status == 'Done'
        card.values
      end
    end
  end
end
