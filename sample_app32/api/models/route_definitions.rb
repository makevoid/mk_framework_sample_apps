# frozen_string_literal: true

module SampleApp32
  class RouteDefinition < Sequel::Model(DB[:route_definitions])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :name, :site_ids]
    end
  end
end
