# frozen_string_literal: true

module SampleApp7
  # Parses card edits and validates the optional calendar date.
  module CardAttributes
    def attributes(request, move: false)
      fields = { status: String, position: [Integer, String] }
      unless move
        fields.merge!(title: [String, NilClass], description: [String, NilClass], priority: String,
                      assignee: [String, NilClass], due_date: [String, NilClass], archived: :boolean)
      end
      values = request.input.permit(**fields)
      values[:position] = request.input.integer(:position, default: 0) if values.key?(:position)
      raise MK::BadRequest, 'Supply status or position to move a card' if move && values.empty?

      values[:due_date] = parse_due_date(values[:due_date]) if values[:due_date]
      values
    end

    def parse_due_date(value)
      raise ArgumentError unless value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      date = Date.iso8601(value)
      raise ArgumentError unless date.iso8601 == value

      date
    rescue ArgumentError
      raise MK::ValidationError.new(details: { due_date: ['must be a valid YYYY-MM-DD date'] })
    end
  end
end
