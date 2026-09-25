# frozen_string_literal: true

module SampleApp25
  class SourcesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :sources)
    end
  end
end
