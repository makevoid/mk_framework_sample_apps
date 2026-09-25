# frozen_string_literal: true

module SampleApp23
  class StagesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :stages)
    end
  end
end
