# frozen_string_literal: true

module SampleApp22
  class SectionsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :sections)
    end
  end
end
