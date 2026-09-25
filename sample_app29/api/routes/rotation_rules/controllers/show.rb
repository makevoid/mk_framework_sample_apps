# frozen_string_literal: true

module SampleApp29
  class RotationRulesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :rotation_rules)
    end
  end
end
