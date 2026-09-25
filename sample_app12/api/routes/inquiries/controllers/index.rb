# frozen_string_literal: true

module SampleApp12
  # Handles inquiries requests for the index action.
  class InquiriesIndexController < MK::Controller
    route do |r|
      Market.inquiries(r, :index)
    end
  end
end
