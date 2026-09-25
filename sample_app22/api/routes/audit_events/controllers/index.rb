# frozen_string_literal: true

module SampleApp22
  class AuditEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :audit_events)
    end
  end
end
