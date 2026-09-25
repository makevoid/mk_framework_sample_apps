# frozen_string_literal: true

module SampleApp12
  # Handles manage listings requests for the show action.
  class ManageListingsShowController < MK::Controller
    route do |r|
      Market.show(r, manage: true)
    end
  end
end
