# frozen_string_literal: true

module SampleApp26
  class ScoreEntriesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :score_entries)
    end
  end
end
