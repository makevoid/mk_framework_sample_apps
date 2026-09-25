# frozen_string_literal: true

module SampleApp22
  class StoriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :stories)
    end
  end
end
