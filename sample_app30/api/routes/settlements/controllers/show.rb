# frozen_string_literal: true

module SampleApp30
  class SettlementsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :settlements)
    end
  end
end
