# frozen_string_literal: true

module SampleApp22
  class SourcesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :sources)
    end
  end
end
