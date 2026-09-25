# frozen_string_literal: true

module SampleApp12
  # Handles inquiries requests for the update action.
  class InquiriesUpdateController < MK::Controller
    route do |r|
      Market.inquiries(r, :update)
    end
  end
end
