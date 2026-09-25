# frozen_string_literal: true

module SampleApp31
  class ChannelsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :channels)
    end
  end
end
