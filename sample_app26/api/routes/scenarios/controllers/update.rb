# frozen_string_literal: true

module SampleApp26
  class ScenariosUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :scenarios)
    end
  end
end
