# frozen_string_literal: true

require 'date'

module SampleApp2
  class Checkin < Sequel::Model(DB[:checkins])
    plugin :validation_helpers
    plugin :timestamps

    def validate
      super
      validates_presence [:todo_id, :day]
      validates_unique [:todo_id, :day]
      begin
        parsed = Date.iso8601(day.to_s)
        errors.add(:day, 'must be an ISO date, today or earlier') if parsed.iso8601 != day || parsed > Date.today
      rescue Date::Error
        errors.add(:day, 'must be an ISO calendar date')
      end
    end

    def self.public_attributes_list
      [:id, :todo_id, :day, :created_at]
    end
  end
end
