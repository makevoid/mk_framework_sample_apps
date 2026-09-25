# frozen_string_literal: true

module SampleApp22
  class SectionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :sections)
    end
  end
end
