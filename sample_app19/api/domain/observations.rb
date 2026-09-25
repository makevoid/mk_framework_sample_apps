# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp19
  # Observations operations for domain.
  module Domain
    module_function

    def observations_index(request) = { observations: DB[:observations].where(user_id: Auth.require_user!(request)[:id]).reverse_order(:date, :id).all }

    def observations_create(request) = write_observation(request, true)

    def observations_update(request) = write_observation(request, false)

    def write_observation(request, create)
      user = Auth.require_user!(request)
      input = data(request, title: String, date: String, equipment: String, conditions: String, notes: String, image_url: String, version: Integer)
      DB.transaction(mode: :immediate) do
        row = create ? {} : owned(request, :observations)
        version!(row, input) unless create
        attrs = observation_attributes(row.merge(input), user).merge(version: create ? 1 : row[:version] + 1)
        { observation: save_record(:observations, row, attrs, create) }
      end
    end

    def observation_attributes(values, user)
      day = date(values[:date])
      raise MK::ValidationError, 'Observation date cannot be in the future' if day > Date.today

      { user_id: user[:id], title: text(values[:title], 'Title', 140), date: day, equipment: text(values[:equipment], 'Equipment', 200),
        conditions: text(values[:conditions], 'Sky conditions', 200), notes: values.fetch(:notes, '')[0, 5000], image_url: image!(values.fetch(:image_url, ''), user) }
    end
  end
end
