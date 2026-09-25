# frozen_string_literal: true

module SampleApp22
  class AuditEventsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :audit_events)
    end
  end
end
