# frozen_string_literal: true

module SampleApp22
  class StoriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :stories)
    end
  end
end
