# frozen_string_literal: true

module SampleApp26
  class SessionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :sessions)
    end
  end
end
