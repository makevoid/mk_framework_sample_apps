# frozen_string_literal: true

module SampleApp24
  class ContextRevisionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :context_revisions)
    end
  end
end
