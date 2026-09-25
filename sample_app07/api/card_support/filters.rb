# frozen_string_literal: true

module SampleApp7
  # Applies validated board filters and literal text searches to card queries.
  module CardFilters
    def filtered_dataset(request)
      input = MK::Input.new(request.GET)
      filters = input.permit(status: String, priority: String, assignee: String, q: String, archived: :boolean, overdue: :boolean)
      validate_filters!(filters)
      scope = Card.where(archived: filters.fetch(:archived, false))
      [:status, :priority, :assignee].each { |field| scope = scope.where(field => filters[field]) if filters.key?(field) }
      scope = search_cards(scope, filters[:q])
      scope = overdue_cards(scope, filters)
      scope.order(Sequel.case(Card::STATUSES.each_with_index.to_h, 3, :status), :position, :id)
    end

    def validate_filters!(filters)
      { status: Card::STATUSES, priority: Card::PRIORITIES }.each do |field, choices|
        raise MK::BadRequest, "Invalid parameter: #{field}" if filters.key?(field) && !choices.include?(filters[field])
      end
    end

    def search_cards(scope, query)
      return scope unless query
      raise MK::BadRequest, 'Search is limited to 200 characters' if query.length > 200

      # Escape LIKE wildcards so the search term is treated as literal text.
      term = "%#{query.gsub(/[\\%_]/) { |character| "\\#{character}" }}%"
      scope.where(Sequel.|(Sequel.ilike(:title, term), Sequel.ilike(:description, term)))
    end

    def overdue_cards(scope, filters)
      return scope unless filters.key?(:overdue)

      overdue = Sequel.&(Sequel[:due_date] < Date.today, Sequel.~(status: 'Done'))
      filters[:overdue] ? scope.where(overdue) : scope.where(Sequel.|({ due_date: nil }, Sequel.~(overdue)))
    end
  end
end
