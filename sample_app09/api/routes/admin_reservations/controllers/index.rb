# frozen_string_literal: true

module SampleApp9
  # Handles admin reservations requests for the index action.
  class AdminReservationsIndexController < MK::Controller
    route do |r|
      page = r.page
      query = r.input.permit(q: String).fetch(:q, '').strip
      raise MK::BadRequest, 'Search must be at most 120 characters' if query.length > 120

      scope = DB[:reservations].join(:vehicles, id: :vehicle_id)
      unless query.empty?
        pattern = "%#{scope.escape_like(query)}%"
        columns = [Sequel[:reservations][:reference], Sequel[:reservations][:name], Sequel[:reservations][:email], Sequel[:reservations][:phone], Sequel[:vehicles][:name]]
        scope = scope.where(Sequel.|(*columns.map { |column| Sequel.ilike(column, pattern) }))
      end
      count = scope.count
      rows = scope.select_all(:reservations).select_append(
        Sequel[:vehicles][:name].as(:vehicle_name), Sequel[:vehicles][:image_url],
        Sequel[:vehicles][:year], Sequel[:vehicles][:body_style], Sequel[:vehicles][:price_cents]
      ).order(Sequel.desc(Sequel[:reservations][:created_at]), Sequel.desc(Sequel[:reservations][:id])).limit(page[:limit], page[:offset]).all
      { reservations: rows, total: count, total_reservations: Reservation.count, available_vehicles: Vehicle.where(availability: 'available').count,
        limit: page[:limit], offset: page[:offset] }
    end
  end
end
