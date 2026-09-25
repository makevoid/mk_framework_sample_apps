# frozen_string_literal: true

module SampleApp12
  # Handles manage listings requests for the index action.
  class ManageListingsIndexController < MK::Controller
    route do |r|
      Market.list(r, :manage)
    end
  end
end
