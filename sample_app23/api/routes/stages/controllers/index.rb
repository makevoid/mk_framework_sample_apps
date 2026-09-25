# frozen_string_literal: true

module SampleApp23
  class StagesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :stages)
    end
  end
end
