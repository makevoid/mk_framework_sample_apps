# frozen_string_literal: true

module SampleApp22
  class CorrectionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :corrections)
    end
  end
end
