# frozen_string_literal: true

module SampleApp32
  class SurveyProtocol < Sequel::Model(DB[:survey_protocols])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:project_id, :name, :survey_method, :target_group]
    end
  end
end
