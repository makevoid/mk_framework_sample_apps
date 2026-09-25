# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindowsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :availability_windows)
    end
  end
end
