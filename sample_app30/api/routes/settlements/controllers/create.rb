# frozen_string_literal: true

module SampleApp30
  class SettlementsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :settlements)
    end
  end
end
