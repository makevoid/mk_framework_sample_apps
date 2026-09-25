# frozen_string_literal: true

module SampleApp31
  class ChannelsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :channels)
    end
  end
end
