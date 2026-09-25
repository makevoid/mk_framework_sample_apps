# frozen_string_literal: true

module SampleApp23
  class StagesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :stages)
    end
  end
end
