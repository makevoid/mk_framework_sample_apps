# frozen_string_literal: true

module SampleApp25
  class SourcesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :sources)
    end
  end
end
