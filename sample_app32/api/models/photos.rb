# frozen_string_literal: true

module SampleApp32
  class Photo < Sequel::Model(DB[:photos])
    plugin :defaults_setter
    plugin :validation_helpers
    def validate
      super
      validates_presence [:encounter_id, :caption, :source_type, :content_type]
    end
  end
end
