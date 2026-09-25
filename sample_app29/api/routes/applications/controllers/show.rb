# frozen_string_literal: true

module SampleApp29
  class ApplicationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :applications)
    end
  end
end
