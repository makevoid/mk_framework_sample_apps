# frozen_string_literal: true

module SampleApp23
  class TeamsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :teams)
    end
  end
end
