# frozen_string_literal: true

module SampleApp22
  class PageSlotsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :page_slots)
    end
  end
end
