# frozen_string_literal: true

module SampleApp24
  class LinksShowController < MK::Controller
    route do |r|
      Catalog.show(r, :links)
    end
  end
end
