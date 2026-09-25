# frozen_string_literal: true

module SampleApp32
  class EncountersIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :encounters)
    end
  end
end
