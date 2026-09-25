# frozen_string_literal: true

module SampleApp26
  class ScenariosCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :scenarios)
    end
  end
end
