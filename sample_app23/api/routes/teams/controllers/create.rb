# frozen_string_literal: true

module SampleApp23
  class TeamsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :teams)
    end
  end
end
