# frozen_string_literal: true

module SampleApp21
  class WorkstationsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, Workstation, :workstations)
    end
  end
end
