# frozen_string_literal: true

module SampleApp26
  class ScenariosDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :scenarios)
    end
  end
end
