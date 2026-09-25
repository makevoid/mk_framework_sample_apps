# frozen_string_literal: true

module SampleApp21
  class WorkstationsShowController < MK::Controller
    route do |r|
      Catalog.show(r, Workstation, :workstations)
    end
  end
end
