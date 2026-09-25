# frozen_string_literal: true

module SampleApp23
  class LineupEntriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :lineup_entries)
    end
  end
end
