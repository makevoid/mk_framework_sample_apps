# frozen_string_literal: true

module SampleApp22
  class SectionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :sections)
    end
  end
end
