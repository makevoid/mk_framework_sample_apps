# frozen_string_literal: true

module SampleApp23
  class StagesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :stages)
    end
  end
end
