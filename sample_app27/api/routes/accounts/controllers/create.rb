# frozen_string_literal: true

module SampleApp27
  class AccountsCreateController < MK::Controller
    route do |r|
      Auth.register(r)
    end
  end
end
