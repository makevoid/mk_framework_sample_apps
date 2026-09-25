# frozen_string_literal: true

require 'date'

module SampleApp1
  class Todo < Sequel::Model(DB[:todos])
    plugin :validation_helpers
    plugin :defaults_setter
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_includes ['Anytime', 'Morning', 'Afternoon', 'Evening'], :daypart
      validates_includes 5..480, :minutes
      unless scheduled_on.to_s.empty?
        begin
          errors.add(:scheduled_on, 'must be an ISO calendar date') unless Date.iso8601(scheduled_on).iso8601 == scheduled_on
        rescue Date::Error
          errors.add(:scheduled_on, 'must be an ISO calendar date')
        end
      end
      validates_not_null [:title]
      validates_presence [:title]
      validates_max_length 100, :title
    end

    def self.public_attributes_list
      [:id, :title, :description, :completed, :created_at, :updated_at, :scheduled_on, :daypart, :minutes]
    end
  end
end
