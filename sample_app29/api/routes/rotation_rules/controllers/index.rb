# frozen_string_literal: true

module SampleApp29
  class RotationRulesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :rotation_rules)
    end
  end
end
