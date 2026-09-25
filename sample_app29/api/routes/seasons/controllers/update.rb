# frozen_string_literal: true

module SampleApp29
  class SeasonsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :seasons)
    end
  end
end
