# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Queries operations for market.
  module Market
    def self.listing_hash(listing, user = nil, private: false)
      value = listing.values.reject { |key, _| [:owner_id, :specs_json, :review_note].include?(key) }
      value[:specs] = JSON.parse(listing.specs_json)
      value[:photos] = DB[:photos].where(listing_id: listing.id).order(:position).select_map(:url)
      value[:seller] = DB[:users][id: listing.owner_id][:name]
      value.merge!(listing_user_flags(listing, user))
      value[:review_note] = listing.review_note if private
      value
    end

    def self.listing_user_flags(listing, user)
      { mine: !user.nil? && listing.owner_id == user[:id],
        favorite: !user.nil? && !DB[:favorites][listing_id: listing.id, user_id: user[:id]].nil? }
    end

    def self.list(request, mode = :public)
      user = mode == :public ? Auth.user(request) : Auth.require_user!(request)
      input = request.input.permit(**FILTERS)
      scope = list_scope(user, mode, input)
      page = request.page
      { listings: scope.order(Sequel.desc(:created_at), Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map do |x|
        listing_hash(x, user, private: mode == :manage)
      end, total: scope.count, **page }
    end

    def self.list_scope(user, mode, input)
      scope = mode == :manage ? owned(user) : public_scope
      scope = scope.where(id: DB[:favorites].where(user_id: user[:id]).select(:listing_id)) if mode == :favorites
      scope = scope.where(status: input[:status]) if mode == :manage && !input.fetch(:status, '').empty?
      filter(scope, input)
    end

    def self.show(request, manage: false)
      user = manage ? Auth.require_user!(request) : Auth.user(request)
      item = (manage ? owned(user) : public_scope)[id: request.path_params[:id]] or raise MK::NotFound
      { listing: listing_hash(item, user, private: manage) }
    end
  end
end
