# frozen_string_literal: true

module SampleApp29
  class RotationRulesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :rotation_rules)
    end
  end
end
