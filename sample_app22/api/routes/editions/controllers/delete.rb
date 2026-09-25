# frozen_string_literal: true

module SampleApp22
  class EditionsDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :editions)
    end
  end
end
