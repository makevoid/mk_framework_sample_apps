# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Reports operations for market.
  module Market
    def self.reports(request, action)
      user = action == :create ? Auth.require_user!(request) : Auth.require_user!(request, 'admin')
      return create_report(request, user) if action == :create

      update_report(request) if action == :update
      page = request.page
      scope = DB[:reports].where(status: 'open')
      rows = scope.order(:id).limit(page[:limit], page[:offset])
      { reports: rows.all.map { |row| row.reject { |key, _| key == :user_id }.merge(title: Listing[row[:listing_id]].title) }, total: scope.count, **page }
    end

    def self.create_report(request, user)
      input = request.input.permit(listing_id: Integer, reason: String)
      item = public_scope[id: input[:listing_id]] or raise MK::NotFound
      DB[:reports].insert(listing_id: item.id, user_id: user[:id], reason: text!(input[:reason], 5, 2000, 'Reason'), created_at: Time.now.utc)
      { reported: true }
    end

    def self.update_report(request)
      input = request.input.permit(status: String)
      raise MK::ValidationError, 'Choose resolved or dismissed' unless %w[resolved dismissed].include?(input[:status])

      row = DB[:reports][id: request.path_params[:id]] or raise MK::NotFound
      DB[:reports].where(id: row[:id]).update(status: input[:status])
    end
  end
end
