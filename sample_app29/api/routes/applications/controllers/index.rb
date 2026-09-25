# frozen_string_literal: true

module SampleApp29
  class ApplicationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :applications)
    end
  end
end
