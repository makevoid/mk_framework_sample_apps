# frozen_string_literal: true

module SampleApp32
  class Site < Sequel::Model(DB[:sites])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :name, :habitat, :x, :y]
    end
  end
end
