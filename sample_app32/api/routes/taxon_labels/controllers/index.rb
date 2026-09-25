# frozen_string_literal: true

module SampleApp32
  class TaxonLabelsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :taxon_labels)
    end
  end
end
