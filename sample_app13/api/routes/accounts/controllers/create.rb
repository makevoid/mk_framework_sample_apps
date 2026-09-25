# frozen_string_literal: true

module SampleApp13
  # Handles accounts requests for the create action.
  class AccountsCreateController < MK::Controller
    route do |r|
      Auth.register(r)
    end
  end
end
