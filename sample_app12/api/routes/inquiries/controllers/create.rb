# frozen_string_literal: true

module SampleApp12
  # Handles inquiries requests for the create action.
  class InquiriesCreateController < MK::Controller
    route do |r|
      Market.inquiries(r, :create)
    end
  end
end
