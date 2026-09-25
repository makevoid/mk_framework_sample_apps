# frozen_string_literal: true

module SampleApp22
  class RevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :revisions)
    end
  end
end
