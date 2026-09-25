# frozen_string_literal: true

module SampleApp33
  class LoadsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :loads)
    end
  end
end
