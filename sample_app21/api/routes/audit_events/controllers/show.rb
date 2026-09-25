# frozen_string_literal: true

module SampleApp21
  class AuditEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, AuditEvent, :audit_events)
    end
  end
end
