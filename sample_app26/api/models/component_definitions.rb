# frozen_string_literal: true

module SampleApp26
  class ComponentDefinition < Sequel::Model(DB[:component_definitions])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :kind]
    end
  end
end
