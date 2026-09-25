# frozen_string_literal: true

module SampleApp11
  # Handles manage companies requests for the index action.
  class ManageCompaniesIndexController < MK::Controller
    route do |r|
      user = Auth.require_user!(r, 'employer', 'admin')
      { companies: Board.company_scope(user).order(:name).all }
    end
  end
end
