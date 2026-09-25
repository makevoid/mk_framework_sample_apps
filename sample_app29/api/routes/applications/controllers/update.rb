# frozen_string_literal: true

module SampleApp29
  class ApplicationsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :applications)
    end
  end
end
