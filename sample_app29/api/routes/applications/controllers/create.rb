# frozen_string_literal: true

module SampleApp29
  class ApplicationsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :applications)
    end
  end
end
