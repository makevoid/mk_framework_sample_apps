# frozen_string_literal: true

module SampleApp27
  class SessionsIndexController < MK::Controller
    route do |r|
      { user: Auth.user(r) && Auth.public_user(Auth.user(r)) }
    end
  end
end
