# frozen_string_literal: true

module SampleApp27
  class ResultSnapshot < Sequel::Model(DB[:result_snapshots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :reason, :manifest]
    end
  end
end
