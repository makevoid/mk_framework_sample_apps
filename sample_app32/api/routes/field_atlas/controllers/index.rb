# frozen_string_literal: true

module SampleApp32
  class FieldAtlasIndexController < MK::Controller
    route do |r|
      Atlas.read(r)
    end
  end
end
