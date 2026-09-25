# frozen_string_literal: true

module SampleApp31
  class ChannelsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :channels)
    end
  end
end
