# frozen_string_literal: true

module SampleApp31
  class ChannelsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :channels)
    end
  end
end
