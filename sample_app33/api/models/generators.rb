# frozen_string_literal: true

module SampleApp33
  class Generator < Sequel::Model(DB[:generators])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :key, :name, :kind]
    end
  end
end
