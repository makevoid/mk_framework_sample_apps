# frozen_string_literal: true

module SampleApp30
  class Settlement < Sequel::Model(DB[:settlements])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:name, :kind, :description]
    end
  end
end
