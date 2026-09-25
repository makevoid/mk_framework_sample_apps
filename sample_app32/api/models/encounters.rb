# frozen_string_literal: true

module SampleApp32
  class Encounter < Sequel::Model(DB[:encounters])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:visit_id, :site_id, :title, :occurred_minute]
    end
  end
end
