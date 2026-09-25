# frozen_string_literal: true

module SampleApp5
  class CardsUpdateController < MK::Controller
    route do |r|
      record = Card[r.path_params.fetch(:id)] or raise MK::NotFound, 'Card not found'
      attributes = r.input.permit(
        title: [String, NilClass],
        description: [String, NilClass],
        status: String,
        deliverable: String,
        due_on: String,
        blocker: String,
        brief_ready: :boolean,
        proof_ready: :boolean,
        approved: :boolean
      )
      record.set(attributes)
    end
  end
end
