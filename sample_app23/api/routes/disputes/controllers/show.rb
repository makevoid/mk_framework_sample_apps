# frozen_string_literal: true

module SampleApp23
  class DisputesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :disputes)
    end
  end
end
