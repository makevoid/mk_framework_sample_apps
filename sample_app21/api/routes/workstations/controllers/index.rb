# frozen_string_literal: true

module SampleApp21
  class WorkstationsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, Workstation, :workstations)
    end
  end
end
