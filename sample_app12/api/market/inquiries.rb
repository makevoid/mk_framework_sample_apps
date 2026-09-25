# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp12
  # Inquiries operations for market.
  module Market
    def self.inquiries(request, action)
      user = Auth.require_user!(request)
      scope = DB[:inquiries].where(Sequel.expr(buyer_id: user[:id]) | Sequel.expr(listing_id: Listing.where(owner_id: user[:id]).select(:id)))
      create_inquiry(request, user) if action == :create
      reply_to_inquiry(request, scope, user) if action == :update
      page = request.page
      rows = scope.order(Sequel.desc(:created_at), Sequel.desc(:id)).limit(page[:limit], page[:offset])
      { inquiries: rows.all.map { |row| inquiry_hash(row, user) }, total: scope.count, **page }
    end

    def self.create_inquiry(request, user)
      input = request.input.permit(listing_id: Integer, message: String)
      item = Listing.where(status: %w[published reserved])[id: input[:listing_id]] or raise MK::Conflict, 'This listing is not accepting inquiries'
      raise MK::Conflict, 'You own this listing' if item.owner_id == user[:id]

      DB[:inquiries].insert(listing_id: item.id, buyer_id: user[:id], message: text!(input[:message], 5, 3000, 'Message'), created_at: Time.now.utc)
    end

    def self.reply_to_inquiry(request, scope, user)
      row = scope[id: request.path_params[:id]] or raise MK::NotFound
      raise MK::Forbidden, 'Only the seller can reply' unless Listing[row[:listing_id]].owner_id == user[:id]

      DB[:inquiries].where(id: row[:id]).update(reply: text!(request.input.permit(reply: String)[:reply], 1, 3000, 'Reply'))
    end

    def self.inquiry_hash(row, user)
      listing = Listing[row[:listing_id]]
      row.slice(:id, :message, :reply, :created_at, :listing_id).merge(title: listing.title, buyer: DB[:users][id: row[:buyer_id]][:name], can_reply: listing.owner_id == user[:id])
    end
  end
end
