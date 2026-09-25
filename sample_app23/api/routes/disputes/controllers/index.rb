# frozen_string_literal: true

module SampleApp23
  class DisputesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :disputes)
    end
  end
end
