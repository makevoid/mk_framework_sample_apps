# frozen_string_literal: true

module SampleApp21
  class WorkstationsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, Workstation, :workstations)
    end
  end
end
