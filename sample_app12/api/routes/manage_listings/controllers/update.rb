# frozen_string_literal: true

module SampleApp12
  # Handles manage listings requests for the update action.
  class ManageListingsUpdateController < MK::Controller
    route do |r|
      Market.save(r, r.path_params[:id])
    end
  end
end
