# frozen_string_literal: true

module SampleApp4
  # Sequel model and validation rules for post records.
  class Post < Sequel::Model(DB[:posts])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    one_to_many :comments, class: 'SampleApp4::Comment'

    def validate
      super
      validates_presence [:title]
      validates_max_length 100, :title
    end

    def self.public_attributes_list
      [:id, :title, :description, :created_at, :updated_at]
    end
  end
end
