# frozen_string_literal: true

module SampleApp33
  class LoadsCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :loads)
    end
  end
end
