# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp20
  # Plant writes operations for domain.
  module Domain
    module_function

    def plants_create(request) = write_plant(request, true)

    def plants_update(request) = write_plant(request, false)

    def write_plant(request, create)
      user = Auth.require_user!(request)
      input = data(request, name: String, species: String, location: String, light: String, notes: String, image_url: String, acquired_on: String,
                            water_every: Integer, feed_every: Integer, archived: [TrueClass, FalseClass], version: Integer)
      DB.transaction(mode: :immediate) do
        row = create ? default_plant : owned(request, :plants)
        version!(row, input) unless create
        attrs = plant_attributes(row.merge(input), user).merge(version: create ? 1 : row[:version] + 1)
        { plant: decorate(save_record(:plants, row, attrs, create)) }
      end
    end

    def default_plant
      { light: 'bright_indirect', water_every: 7, feed_every: 30, image_url: 'monstera', notes: '', archived: false }
    end

    def plant_attributes(values, user)
      care = plant_care_attributes(values)
      care.merge(user_id: user[:id], name: text(values[:name], 'Plant name', 100), species: text(values[:species], 'Species', 100),
                 location: text(values[:location], 'Location', 100), notes: values[:notes].to_s[0, 5000],
                 image_url: image!(values[:image_url], user, %w[monstera fern rubber]))
    end

    def plant_care_attributes(values)
      raise MK::ValidationError, 'Choose a light level' unless LIGHT.include?(values[:light])
      raise MK::ValidationError, 'Care intervals must be between 1 and 365 days' unless [values[:water_every], values[:feed_every]].all? { |value| (1..365).cover?(value) }

      day = date(values[:acquired_on])
      raise MK::ValidationError, 'Acquired date cannot be in the future' if day > Date.today

      { light: values[:light], acquired_on: day, water_every: values[:water_every], feed_every: values[:feed_every], archived: values[:archived] }
    end

    def plants_delete(request)
      row = owned(request, :plants)
      DB[:plants].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
