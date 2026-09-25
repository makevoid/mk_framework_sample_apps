# frozen_string_literal: true

module SampleApp11
  # Handles manage companies requests for the update action.
  class ManageCompaniesUpdateController < MK::Controller
    route do |r|
      Board.save_company(r)
    end
  end
end
