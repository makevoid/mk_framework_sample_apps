# frozen_string_literal: true

module SampleApp29
  class ApplicationsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :applications)
    end
  end
end
