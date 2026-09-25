# frozen_string_literal: true

module SampleApp33
  class TaskWindow < Sequel::Model(DB[:task_windows])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:load_id, :earliest, :latest, :scheduled_start, :energy_units]
    end
  end
end
