# frozen_string_literal: true

module SampleApp29
  class RotationRulesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :rotation_rules)
    end
  end
end
