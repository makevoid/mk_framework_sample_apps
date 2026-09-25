# frozen_string_literal: true

module SampleApp22
  class SourcesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :sources)
    end
  end
end
