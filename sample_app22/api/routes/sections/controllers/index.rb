# frozen_string_literal: true

module SampleApp22
  class SectionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :sections)
    end
  end
end
