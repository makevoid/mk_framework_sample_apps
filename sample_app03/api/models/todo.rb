# frozen_string_literal: true

module SampleApp3
  # Sequel model and validation rules for todo records.
  class Todo < Sequel::Model(DB[:todos])
    plugin :validation_helpers
    plugin :defaults_setter
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_includes 1..5, :impact
      validates_includes 1..5, :effort
      validates_includes 0..100, :confidence
      validates_max_length 2000, :hypothesis
      validates_presence [:title]
      validates_max_length 100, :title
    end

    def self.public_attributes_list
      [:id, :title, :description, :completed, :created_at, :updated_at, :impact, :effort, :confidence, :hypothesis]
    end
  end
end
