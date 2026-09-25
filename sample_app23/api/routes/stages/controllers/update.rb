# frozen_string_literal: true

module SampleApp23
  class StagesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :stages)
    end
  end
end
