# frozen_string_literal: true

module SampleApp32
  class EncountersShowController < MK::Controller
    route do |r|
      Catalog.show(r, :encounters)
    end
  end
end
