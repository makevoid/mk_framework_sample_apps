# frozen_string_literal: true

module SampleApp27
  class SessionsDeleteController < MK::Controller
    route do |r|
      Auth.logout(r)
    end
  end
end
