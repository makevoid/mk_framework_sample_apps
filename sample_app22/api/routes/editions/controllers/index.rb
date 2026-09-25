# frozen_string_literal: true

module SampleApp22
  class EditionsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :editions)
    end
  end
end
