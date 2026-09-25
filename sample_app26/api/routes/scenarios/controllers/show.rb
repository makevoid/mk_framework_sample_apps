# frozen_string_literal: true

module SampleApp26
  class ScenariosShowController < MK::Controller
    route do |r|
      Catalog.show(r, :scenarios)
    end
  end
end
