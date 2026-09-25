# frozen_string_literal: true

module SampleApp25
  class AtlasIndexController < MK::Controller
    route do |r|
      Atlas.workspace(r)
    end
  end
end
