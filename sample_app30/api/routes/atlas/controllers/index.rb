# frozen_string_literal: true

module SampleApp30
  class AtlasIndexController < MK::Controller
    route do |r|
      Atlas.load(r)
    end
  end
end
