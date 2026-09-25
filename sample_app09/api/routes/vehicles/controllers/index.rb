# frozen_string_literal: true

module SampleApp9
  # Handles vehicles requests for the index action.
  class VehiclesIndexController < MK::Controller
    route do |r|
      page = r.page
      filters = r.input.permit(body_style: String, availability: String)
      scope = Vehicle.order(:id)
      filters.each do |field, value|
        choices = field == :body_style ? %w[sedan coupe] : %w[available reserved]
        raise MK::BadRequest, "Invalid parameter: #{field}" unless choices.include?(value)

        scope = scope.where(field => value)
      end
      scope.limit(page[:limit], page[:offset])
    end
  end
end
