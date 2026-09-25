# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp18
  # Request edits operations for domain.
  module Domain
    module_function

    def requests_update(request)
      user = Auth.require_user!(request)
      input = data(request, title: String, description: String, tag: String, image_url: String, status: String, version: Integer, release_id: Integer)
      row = DB.transaction(mode: :immediate) do
        current = request_row(request)
        authorize_edit!(request, current, user)
        version!(current, input)
        updates = edited_attributes(current, input, user)
        apply_status!(request, current, input, updates)
        apply_release!(request, current, input, updates)
        DB[:requests].where(id: current[:id]).update(updates.merge(version: current[:version] + 1))
        DB[:requests][id: current[:id]]
      end
      { request: decorate(row, request) }
    end

    def authorize_edit!(request, row, user)
      raise MK::Forbidden, 'Only the author or maintainer can edit' unless admin?(request) || row[:user_id] == user[:id]
      raise MK::Conflict, 'Merged requests are read-only' if row[:status] == 'merged'
    end

    def edited_attributes(row, input, user)
      updates = {}
      { title: 140, description: 5000 }.each { |key, length| updates[key] = text(input[key], key.to_s, length) if input.key?(key) }
      updates[:image_url] = image!(input[:image_url], user) if input.key?(:image_url) && input[:image_url] != row[:image_url]
      if input.key?(:tag)
        raise MK::ValidationError, 'Invalid tag' unless TAGS.include?(input[:tag])

        updates[:tag] = input[:tag]
      end
      updates
    end

    def apply_status!(request, row, input, updates)
      if input.key?(:status) && input[:status] != row[:status]
        user = admin(request)
        raise MK::ValidationError, 'Invalid status' unless (STATUSES - ['merged']).include?(input[:status])

        updates[:status] = input[:status]
        record_history(row, input[:status], user)
      elsif !admin?(request) && updates.any? && row[:status] != 'pending'
        updates[:status] = 'pending'
        updates[:release_id] = nil
        record_history(row, 'pending', Auth.require_user!(request), 'Author edit awaiting review')
      end
    end

    def apply_release!(request, row, input, updates)
      if input.key?(:release_id)
        admin(request)
        release = DB[:releases][id: input[:release_id]] or raise MK::ValidationError, 'Release not found'
        raise MK::ValidationError, 'Only shipped requests can link to a release' unless updates.fetch(:status, row[:status]) == 'shipped'

        updates[:release_id] = release[:id]
      end
      updates[:release_id] = nil if updates[:status] && updates[:status] != 'shipped'
    end

    def requests_delete(request)
      user = Auth.require_user!(request)
      row = request_row(request)
      raise MK::Forbidden unless admin?(request) || (row[:user_id] == user[:id] && row[:status] == 'pending')
      raise MK::Conflict, 'Merged history must be preserved' if row[:merged_into] || DB[:requests][merged_into: row[:id]]

      DB[:requests].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
