# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindowsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :availability_windows)
    end
  end
end
