# frozen_string_literal: true

module SampleApp26
  class SessionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :sessions)
    end
  end
end
