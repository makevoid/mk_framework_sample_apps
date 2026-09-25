# frozen_string_literal: true

module SampleApp22
  class ClaimsIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :claims)
    end
  end
end
