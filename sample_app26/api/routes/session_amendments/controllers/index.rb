# frozen_string_literal: true

module SampleApp26
  class SessionAmendmentsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :session_amendments)
    end
  end
end
