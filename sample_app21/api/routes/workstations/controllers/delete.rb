# frozen_string_literal: true

module SampleApp21
  class WorkstationsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, Workstation, :workstations)
    end
  end
end
