# frozen_string_literal: true

module SampleApp26
  class ScenariosIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :scenarios)
    end
  end
end
