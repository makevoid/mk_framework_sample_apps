# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Saved searches operations for market.
  module Market
    def self.favorite(request, remove: false)
      user = Auth.require_user!(request)
      id = remove ? request.path_params[:id] : request.input.permit(listing_id: Integer)[:listing_id]
      item = public_scope[id: id] or raise MK::NotFound
      scope = DB[:favorites].where(user_id: user[:id], listing_id: item.id)
      remove ? scope.delete : DB[:favorites].insert_conflict.insert(user_id: user[:id], listing_id: item.id)
      { saved: !remove }
    end

    def self.searches(request, action)
      user = Auth.require_user!(request)
      scope = DB[:saved_searches].where(user_id: user[:id])
      create_search(request, scope, user) if action == :create
      delete_search(request, scope) if action == :delete
      { searches: scope.order(:id).all.map { |row| row.slice(:id, :name).merge(filters: JSON.parse(row[:filters_json])) } }
    end

    def self.create_search(request, scope, user)
      input = request.input.permit(name: String, filters: Hash)
      name = text!(input[:name], 1, 100, 'Search name')
      values = input.fetch(:filters, {}).transform_keys(&:to_sym)
      valid = (values.keys - (FILTERS.keys - [:status])).empty? && values.values.all? { |value| value.is_a?(String) || value.is_a?(Integer) }
      raise MK::BadRequest, 'Invalid search filters' unless valid

      filter(public_scope, values)
      raise MK::Conflict, 'Keep up to 30 saved searches' if scope.count >= 30

      scope.insert(user_id: user[:id], name: name, filters_json: JSON.generate(values))
    end

    def self.delete_search(request, scope)
      row = scope[id: request.path_params[:id]] or raise MK::NotFound
      scope.where(id: row[:id]).delete
    end
  end
end
