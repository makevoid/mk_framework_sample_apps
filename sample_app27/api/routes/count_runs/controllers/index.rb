# frozen_string_literal: true

module SampleApp27
  class CountRunsIndexController < MK::Controller
    route do |r|
      CatalogReads.index(r, :count_runs)
    end
  end
end
