# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp18
  # Request queries operations for domain.
  module Domain
    module_function

    def catalog_index(request) = { statuses: STATUSES, tags: TAGS, counts: %w[under_review planned in_progress shipped].to_h { |s| [s, public_requests.where(status: s).count] } }

    def requests_index(request)
      input = data(request, q: String, status: String, tag: String, sort: String, mine: String)
      dataset = filtered_requests(request, input)
      count = dataset.count
      dataset = ordered_requests(dataset, input[:sort])
      { requests: dataset.limit(*paging(request)).all.map { |row| decorate(row, request) }, total: count }
    end

    def filtered_requests(request, input)
      dataset = visible(request).exclude(status: 'merged')
      dataset = dataset.where(user_id: Auth.require_user!(request)[:id]) if input[:mine] == 'true'
      [:status, :tag].each { |field| dataset = dataset.where(field => input[field]) unless input[field].to_s.empty? }
      dataset = dataset.where(Sequel.ilike(:title, "%#{dataset.escape_like(input[:q])}%")) unless input[:q].to_s.empty?
      dataset
    end

    def ordered_requests(dataset, order)
      return dataset.reverse_order(:created_at, :id) if order == 'newest'

      # Correlated vote count orders the full dataset before pagination.
      votes = DB[:votes].where(Sequel[:votes][:request_id] => Sequel[:requests][:id]).select(Sequel.function(:count, Sequel.lit('*')))
      dataset.order(Sequel.desc(votes), Sequel.desc(:id))
    end

    def requests_show(request)
      row = request_row(request)
      { request: decorate(row, request), comments: DB[:comments].where(request_id: row[:id]).order(:created_at, :id).all.map do |c|
        c.merge(author: DB[:users][id: c[:user_id]][:name])
      end, history: DB[:history].where(request_id: row[:id]).order(:id).all, release: row[:release_id] && DB[:releases].where(id: row[:release_id], published: true).first }
    end

    def requests_create(request)
      user = Auth.require_user!(request)
      input = data(request, title: String, description: String, tag: String, image_url: String)
      tag = input.fetch(:tag, 'experience')
      raise MK::ValidationError, 'Choose a valid tag' unless TAGS.include?(tag)

      row = nil
      DB.transaction(mode: :immediate) do
        key = DB[:requests].insert(user_id: user[:id], title: text(input[:title], 'Title', 140), description: text(input[:description], 'Problem'), tag: tag,
                                   image_url: image!(input.fetch(:image_url, ''), user), status: 'pending', created_at: Time.now.utc)
        row = DB[:requests][id: key]
        record_history(row.merge(status: nil), 'pending', user, 'Submitted for moderation')
      end
      { request: decorate(row, request) }
    end
  end
end
