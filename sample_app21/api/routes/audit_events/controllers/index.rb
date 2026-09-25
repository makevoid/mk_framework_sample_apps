# frozen_string_literal: true

module SampleApp21
  class AuditEventsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, AuditEvent, :audit_events)
    end
  end
end
