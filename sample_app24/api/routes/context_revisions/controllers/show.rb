# frozen_string_literal: true

module SampleApp24
  class ContextRevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :context_revisions)
    end
  end
end
