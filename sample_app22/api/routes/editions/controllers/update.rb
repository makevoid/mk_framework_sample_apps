# frozen_string_literal: true

module SampleApp22
  class EditionsUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :editions)
    end
  end
end
