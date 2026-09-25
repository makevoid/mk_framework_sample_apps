# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp20
  # Growth operations for domain.
  module Domain
    module_function

    def growth_entries_create(request) = write_growth(request, true)

    def growth_entries_update(request) = write_growth(request, false)

    def write_growth(request, create)
      user = Auth.require_user!(request)
      input = data(request, plant_id: Integer, title: String, date: String, notes: String, image_url: String, height_cm: Integer, version: Integer)
      DB.transaction(mode: :immediate) do
        row = create ? {} : (DB[:growth_entries][id: id(request)] or raise MK::NotFound)
        parent = owned(request, :plants, create ? input[:plant_id] : row[:plant_id])
        version!(row, input) unless create
        raise MK::Conflict, 'Restore the plant before recording growth' if parent[:archived]

        attrs = growth_attributes(row.merge(input), parent, user).merge(version: create ? 1 : row[:version] + 1)
        { growth_entry: save_record(:growth_entries, row, attrs, create) }
      end
    end

    def growth_attributes(values, parent, user)
      day = date(values[:date])
      raise MK::ValidationError, 'Growth date must be between acquisition and today' unless (parent[:acquired_on]..Date.today).cover?(day)
      raise MK::ValidationError, 'Height must be between 1 and 10000 cm' if values[:height_cm] && !(1..10_000).cover?(values[:height_cm])

      { plant_id: parent[:id], title: text(values[:title], 'Milestone', 140), date: day, notes: values.fetch(:notes, '')[0, 5000],
        image_url: image!(values.fetch(:image_url, ''), user), height_cm: values[:height_cm] }
    end

    def growth_entries_delete(request)
      row = DB[:growth_entries][id: id(request)] or raise MK::NotFound
      owned(request, :plants, row[:plant_id])
      DB[:growth_entries].where(id: row[:id]).delete
      { deleted: true }
    end
  end
end
