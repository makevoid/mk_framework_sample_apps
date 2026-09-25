# frozen_string_literal: true

module SampleApp29
  class RotationRulesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :rotation_rules)
    end
  end
end
