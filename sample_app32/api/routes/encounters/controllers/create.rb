# frozen_string_literal: true

module SampleApp32
  class EncountersCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :encounters)
    end
  end
end
