# frozen_string_literal: true

module SampleApp30
  class SettlementsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :settlements)
    end
  end
end
