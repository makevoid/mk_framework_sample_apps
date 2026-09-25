# frozen_string_literal: true

require 'time'
require 'date'
module SampleApp17
  # Provides output behavior for the sample applications.
  module Output
    def self.json(value)
      case value
      when Hash then value.transform_values { |item| json(item) }
      when Array then value.map { |item| json(item) }
      when Time, DateTime then value.iso8601
      when Date then value.iso8601
      else value
      end
    end
  end
end
