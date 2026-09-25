# frozen_string_literal: true

module SampleApp22
  class PageSlotsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :page_slots)
    end
  end
end
