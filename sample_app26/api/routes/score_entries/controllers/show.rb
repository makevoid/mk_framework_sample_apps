# frozen_string_literal: true

module SampleApp26
  class ScoreEntriesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :score_entries)
    end
  end
end
