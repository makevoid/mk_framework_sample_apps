# frozen_string_literal: true

module SampleApp27
  class SessionsCreateController < MK::Controller
    route do |r|
      Auth.login(r)
    end
  end
end
