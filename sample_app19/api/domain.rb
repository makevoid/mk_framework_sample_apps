# frozen_string_literal: true

require 'date'
module SampleApp19
  # Implements this sample’s authorized resource workflows.
  module Domain
    module_function

    def data(request, schema) = request.input.permit(**schema)
    def id(request) = Integer(request.path_params[:id])

    def text(value, label, max = 5000)
      value = value.to_s.strip
      raise MK::ValidationError, "#{label} is required (maximum #{max} characters)" unless (1..max).cover?(value.length)

      value
    end

    def date(value)
      raise ArgumentError unless /\A\d{4}-\d{2}-\d{2}\z/.match?(value.to_s)

      Date.iso8601(value.to_s)
    rescue ArgumentError
      raise MK::ValidationError, 'Enter a valid date'
    end

    def owned(request, table, key = id(request))
      user = Auth.require_user!(request)
      DB[table][id: key, user_id: user[:id]] or raise MK::NotFound
    end

    def version!(row, input)
      raise MK::Conflict, 'This record changed. Reload before editing.' unless input[:version] == row[:version]
    end

    def image!(value, user, presets = [])
      return value if value == '' || presets.include?(value)

      match = %r{\A/uploads/([a-f0-9]{32})\z}.match(value.to_s)
      raise MK::ValidationError, 'Choose an image uploaded by your account' unless match && DB[:uploads][id: match[1], user_id: user[:id]]

      value
    end

    def paging(request)
      limit = request.input.integer(:limit, default: 24, min: 1, max: 100)
      offset = request.input.integer(:offset, default: 0, min: 0, max: 100_000)
      [limit, offset]
    end

    def save_record(table, row, attributes, create)
      key = create ? DB[table].insert(attributes) : row[:id]
      DB[table].where(id: key).update(attributes) unless create
      DB[table][id: key]
    end

    def visible_upload(request, key)
      user = Auth.require_user!(request)
      DB[:uploads][id: key, user_id: user[:id]]
    end
  end
end
require_relative 'nasa'
# Implements this sample’s authorized resource workflows.
module SampleApp19::Domain
  def self.observations_delete(request)
    row = owned(request, :observations)
    SampleApp19::DB[:observations].where(id: row[:id]).delete
    { deleted: true }
  end
end

require_relative 'domain/discovery'
require_relative 'domain/collections'
require_relative 'domain/observations'
