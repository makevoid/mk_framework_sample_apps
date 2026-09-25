# frozen_string_literal: true

module SampleApp28
  class RunsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :runs)
    end
  end
end
