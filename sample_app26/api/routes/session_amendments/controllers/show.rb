# frozen_string_literal: true

module SampleApp26
  class SessionAmendmentsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :session_amendments)
    end
  end
end
