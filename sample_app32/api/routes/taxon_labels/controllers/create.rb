# frozen_string_literal: true

module SampleApp32
  class TaxonLabelsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :taxon_labels)
    end
  end
end
