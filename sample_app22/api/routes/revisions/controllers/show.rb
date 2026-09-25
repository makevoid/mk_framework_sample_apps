# frozen_string_literal: true

module SampleApp22
  class RevisionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :revisions)
    end
  end
end
