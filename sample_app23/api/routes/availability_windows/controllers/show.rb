# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindowsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :availability_windows)
    end
  end
end
