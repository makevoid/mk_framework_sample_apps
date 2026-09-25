# frozen_string_literal: true

module SampleApp33
  class LoadsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :loads)
    end
  end
end
