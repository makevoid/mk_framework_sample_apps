# frozen_string_literal: true

module SampleApp31
  class Channel < Sequel::Model(DB[:channels])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:revision_id, :from_node_id, :to_node_id, :name, :capacity, :loss_pct]
    end
  end
end
