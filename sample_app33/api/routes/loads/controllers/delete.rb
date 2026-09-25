# frozen_string_literal: true

module SampleApp33
  class LoadsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :loads)
    end
  end
end
