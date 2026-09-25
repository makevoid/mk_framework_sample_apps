# frozen_string_literal: true

module SampleApp32
  class Project < Sequel::Model(DB[:projects])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:name]
    end
  end
end
