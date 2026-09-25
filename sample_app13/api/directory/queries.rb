# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp13
  # Queries operations for directory.
  module Directory
    def self.place_hash(place)
      amenities = DB[:amenities].where(id: DB[:place_amenities].where(place_id: place.id).select(:amenity_id))
      place.values.reject { |key, _| [:photos_json, :visible].include?(key) }
           .merge(photos: JSON.parse(place.photos_json), amenities: amenities.order(:name).select_map(:name))
    end

    def self.list(request)
      coordinates = [:west, :south, :east, :north].to_h { |key| [key, [String, Float, Integer]] }
      input = request.input.permit(q: String, category: String, amenities: String, **coordinates)
      scope = filter_places(input)
      page = request.page
      { places: scope.order(:name, :id).limit(page[:limit], page[:offset]).all.map { |place| place_hash(place) }, total: scope.count, **page }
    end

    def self.filter_places(input)
      scope = Place.where(visible: true)
      scope = scope.where(category: input[:category]) unless input.fetch(:category, '').empty?
      scope = search_places(scope, input.fetch(:q, ''))
      scope = filter_amenities(scope, input.fetch(:amenities, ''))
      filter_bounds(scope, input)
    end

    def self.search_places(scope, query)
      return scope if query.empty?

      pattern = "%#{scope.escape_like(text!(query, 1, 120, 'Search'))}%"
      scope.where(Sequel.ilike(:name, pattern) | Sequel.ilike(:description, pattern))
    end

    def self.filter_amenities(scope, value)
      amenities = value.split(',').reject(&:empty?).uniq
      raise MK::BadRequest, 'Choose known amenities' unless (amenities - AMENITIES).empty?

      amenities.reduce(scope) do |dataset, name|
        ids = DB[:amenities].where(name: name).select(:id)
        dataset.where(id: DB[:place_amenities].where(amenity_id: ids).select(:place_id))
      end
    end

    def self.show(request)
      place = Place.where(visible: true)[id: request.path_params[:id]] or raise MK::NotFound
      { place: place_hash(place) }
    end
  end
end
