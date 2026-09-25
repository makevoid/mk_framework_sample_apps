# frozen_string_literal: true

module SampleApp23
  class LineupEntriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :lineup_entries)
    end
  end
end
