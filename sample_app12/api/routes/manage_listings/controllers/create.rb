# frozen_string_literal: true

module SampleApp12
  # Handles manage listings requests for the create action.
  class ManageListingsCreateController < MK::Controller
    route do |r|
      Market.save(r)
    end
  end
end
