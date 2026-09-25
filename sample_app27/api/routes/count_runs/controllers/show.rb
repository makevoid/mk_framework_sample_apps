# frozen_string_literal: true

module SampleApp27
  class CountRunsShowController < MK::Controller
    route do |r|
      CatalogReads.show(r, :count_runs)
    end
  end
end
