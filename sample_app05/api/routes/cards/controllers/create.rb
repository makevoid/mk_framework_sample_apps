# frozen_string_literal: true

module SampleApp5
  class CardsCreateController < MK::Controller
    route do |r|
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
      Card.new(attributes)
    end
  end
end
