# frozen_string_literal: true

module SampleApp22
  class SectionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :sections)
    end
  end
end
