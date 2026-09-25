# frozen_string_literal: true

module SampleApp23
  class TeamsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :teams)
    end
  end
end
