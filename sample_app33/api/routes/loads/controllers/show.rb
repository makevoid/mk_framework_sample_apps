# frozen_string_literal: true

module SampleApp33
  class LoadsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :loads)
    end
  end
end
