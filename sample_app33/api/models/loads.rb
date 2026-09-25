# frozen_string_literal: true

module SampleApp33
  class Load < Sequel::Model(DB[:loads])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :key, :name, :kind, :priority]
    end
  end
end
