# frozen_string_literal: true

module SampleApp26
  class ScoreEntry < Sequel::Model(DB[:score_entries])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:notes]
    end
  end
end
