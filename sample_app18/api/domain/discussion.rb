# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp18
  # Discussion operations for domain.
  module Domain
    module_function

    def votes_create(request)
      user = Auth.require_user!(request)
      input = data(request, request_id: Integer)
      DB.transaction(mode: :immediate) do
        row = request_row(request, input[:request_id])
        raise MK::Conflict, 'Vote on an accepted, active idea' if %w[pending declined merged].include?(row[:status])

        DB[:votes].insert_conflict(target: [:request_id, :user_id]).insert(request_id: row[:id], user_id: user[:id])
        { request: decorate(row, request) }
      end
    end

    def votes_delete(request)
      user = Auth.require_user!(request)
      row = request_row(request)
      DB[:votes].where(request_id: row[:id], user_id: user[:id]).delete
      { request: decorate(row, request) }
    end

    def comments_create(request)
      user = Auth.require_user!(request)
      input = data(request, request_id: Integer, body: String)
      DB.transaction(mode: :immediate) do
        row = request_row(request, input[:request_id])
        raise MK::Conflict, 'Discuss the destination idea instead' if row[:status] == 'merged'

        key = DB[:comments].insert(request_id: row[:id], user_id: user[:id], body: text(input[:body], 'Comment', 2000), created_at: Time.now.utc)
        { comment: DB[:comments][id: key] }
      end
    end

    def comments_update(request)
      user = Auth.require_user!(request)
      row = DB[:comments][id: id(request)] or raise MK::NotFound
      request_row(request, row[:request_id])
      raise MK::Forbidden unless row[:user_id] == user[:id] || admin?(request)

      DB[:comments].where(id: row[:id]).update(body: text(data(request, body: String)[:body], 'Comment', 2000))
      { comment: DB[:comments][id: row[:id]] }
    end

    def comments_delete(request)
      user = Auth.require_user!(request)
      row = DB[:comments][id: id(request)] or raise MK::NotFound
      request_row(request, row[:request_id])
      raise MK::Forbidden unless row[:user_id] == user[:id] || admin?(request)

      DB[:comments].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
