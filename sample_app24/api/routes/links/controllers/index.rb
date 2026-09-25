# frozen_string_literal: true

module SampleApp24
  class LinksIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :links)
    end
  end
end
