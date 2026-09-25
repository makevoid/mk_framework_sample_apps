# frozen_string_literal: true

module SampleApp25
  class SourcesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :sources)
    end
  end
end
