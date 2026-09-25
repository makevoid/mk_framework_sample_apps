# frozen_string_literal: true

require 'date'

module SampleApp5
  # Sequel model and validation rules for card records.
  class Card < Sequel::Model(DB[:cards])
    plugin :validation_helpers
    plugin :defaults_setter
    plugin :timestamps, update_on_create: true
    one_to_many :comments, class: 'SampleApp5::Comment'

    def validate
      super
      validates_includes ['Design', 'Editorial', 'Film', 'Digital'], :deliverable
      validates_max_length 500, :blocker
      unless due_on.to_s.empty?
        begin
          errors.add(:due_on, 'must be an ISO calendar date') unless Date.iso8601(due_on).iso8601 == due_on
        rescue Date::Error
          errors.add(:due_on, 'must be an ISO calendar date')
        end
      end
      validates_presence [:title]
      validates_max_length 100, :title
      validates_includes ['Todo', 'In Progress', 'Done'], :status
    end

    def self.public_attributes_list
      [:id, :title, :description, :status, :created_at, :updated_at, :deliverable, :due_on, :blocker, :brief_ready, :proof_ready, :approved]
    end
  end
end
