# frozen_string_literal: true

module SampleApp31
  class ChannelsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :channels)
    end
  end
end
