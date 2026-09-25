# frozen_string_literal: true

module SampleApp22
  class EditionsShowController < MK::Controller
    route do |r|
      Catalog.show(r, :editions)
    end
  end
end
