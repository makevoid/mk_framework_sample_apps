# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindowsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :availability_windows)
    end
  end
end
