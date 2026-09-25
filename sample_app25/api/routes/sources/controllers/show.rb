# frozen_string_literal: true

module SampleApp25
  class SourcesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :sources)
    end
  end
end
