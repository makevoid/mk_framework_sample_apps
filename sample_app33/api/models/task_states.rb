# frozen_string_literal: true

module SampleApp33
  class TaskState < Sequel::Model(DB[:task_states])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:interval_id, :task_key, :opening_remaining, :delivered, :remaining, :status, :reason]
    end
  end
end
