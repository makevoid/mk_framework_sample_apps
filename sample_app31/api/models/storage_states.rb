# frozen_string_literal: true

module SampleApp31
  class StorageState < Sequel::Model(DB[:storage_states])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:turn_id, :node_key, :opening, :closing]
    end
  end
end
