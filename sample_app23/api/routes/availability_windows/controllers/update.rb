# frozen_string_literal: true

module SampleApp23
  class AvailabilityWindowsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :availability_windows)
    end
  end
end
