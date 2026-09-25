# frozen_string_literal: true

module SampleApp2
  class Todo < Sequel::Model(DB[:todos])
    plugin :validation_helpers
    plugin :defaults_setter
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_includes 1..7, :weekly_goal
      validates_max_length 200, :cue
      validates_not_null [:title]
      validates_presence [:title]
      validates_max_length 100, :title
    end

    def self.public_attributes_list
      [:id, :title, :description, :completed, :created_at, :updated_at, :weekly_goal, :cue]
    end
  end
end
