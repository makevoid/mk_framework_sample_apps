# frozen_string_literal: true

module SampleApp32
  class TaxonLabelsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :taxon_labels)
    end
  end
end
