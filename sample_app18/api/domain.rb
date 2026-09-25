# frozen_string_literal: true

require 'date'
module SampleApp18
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

    STATUSES = %w[pending under_review planned in_progress shipped declined merged].freeze
    TAGS = %w[experience integrations performance accessibility].freeze
    def admin(request) = Auth.require_user!(request, 'admin')
    def admin?(request) = Auth.user(request)&.dig(:role) == 'admin'
    def public_requests = DB[:requests].exclude(status: %w[pending declined])

    def visible(request)
      user = Auth.user(request)
      return DB[:requests] if admin?(request)

      user ? DB[:requests].where(Sequel.|({ user_id: user[:id] }, Sequel.~(status: %w[pending declined]))) : public_requests
    end

    def request_row(request, key = id(request)) = visible(request)[id: key] || (raise MK::NotFound)

    def decorate(row, request)
      row.merge(author: DB[:users][id: row[:user_id]][:name], votes: DB[:votes].where(request_id: row[:id]).count,
                voted: !DB[:votes][request_id: row[:id], user_id: Auth.user(request)&.dig(:id)].nil?)
    end

    def record_history(row, status, user, note = '')
      DB[:history].insert(request_id: row[:id], user_id: user[:id], from_status: row[:status], to_status: status, note: note, created_at: Time.now.utc)
    end

    def visible_upload(request, key)
      upload = DB[:uploads][id: key] or return
      return upload if Auth.user(request)&.dig(:id) == upload[:user_id] || admin?(request)

      upload if public_requests[image_url: "/uploads/#{key}"]
    end
  end
end

require_relative 'domain/request_queries'
require_relative 'domain/request_edits'
require_relative 'domain/discussion'
require_relative 'domain/releases'
