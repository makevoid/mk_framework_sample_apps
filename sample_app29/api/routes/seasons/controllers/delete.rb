# frozen_string_literal: true

module SampleApp29
  class SeasonsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :seasons)
    end
  end
end
