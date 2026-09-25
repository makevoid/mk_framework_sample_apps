# frozen_string_literal: true

require 'date'
require 'time'
module SampleApp33
  module Output
    def self.json(value)
      case value
      when Hash then value.transform_values { |item| json(item) }
      when Array then value.map { |item| json(item) }
      when Time, DateTime, Date then value.iso8601
      else value
      end
    end
  end
end
