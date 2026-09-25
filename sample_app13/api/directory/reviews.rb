# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp13
  # Reviews operations for directory.
  module Directory
    def self.review(request)
      user = Auth.require_user!(request, 'admin')
      input = request.input.permit(status: String, review_note: String)
      raise MK::ValidationError, 'Choose approved or rejected' unless %w[approved rejected].include?(input[:status])

      note = text!(input.fetch(:review_note, ''), 0, 2000, 'Review note')
      DB.transaction(mode: :immediate) do
        row = DB[:submissions][id: request.path_params[:id]] or raise MK::NotFound
        raise MK::Conflict, 'This submission has already been reviewed' unless row[:status] == 'pending'

        place_id = input[:status] == 'approved' ? approve_submission(row) : row[:place_id]
        save_review(row, input.merge(place_id: place_id, review_note: note, reviewer_id: user[:id]))
        { submission: submission_hash(DB[:submissions][id: row[:id]]) }
      end
    end

    def self.approve_submission(row)
      place = row[:place_id] ? (Place[id: row[:place_id]] or raise MK::NotFound) : Place.new(version: 0, visible: true)
      raise MK::Conflict, 'A newer edit was approved. Reject this outdated submission and request a new edit.' if place.version != row[:base_version]

      payload = JSON.parse(row[:payload_json], symbolize_names: true)
      photos = payload.delete(:photos)
      amenities = payload.delete(:amenities)
      place.set(payload.merge(photos_json: JSON.generate(photos), version: place.version + 1)).save
      replace_amenities(place.id, amenities)
      place.id
    end

    def self.replace_amenities(place_id, amenities)
      DB[:place_amenities].where(place_id: place_id).delete
      amenities.each do |name|
        amenity_id = DB[:amenities].where(name: name).get(:id) || DB[:amenities].insert(name: name)
        DB[:place_amenities].insert(place_id: place_id, amenity_id: amenity_id)
      end
    end

    def self.visibility(request)
      Auth.require_user!(request, 'admin')
      input = request.input.permit(visible: [TrueClass, FalseClass])
      raise MK::BadRequest, 'Provide visibility' unless input.key?(:visible)

      place = Place[id: request.path_params[:id]] or raise MK::NotFound
      place.update(visible: input[:visible], version: place.version + 1)
      { place: place_hash(place).merge(visible: place.visible) }
    end

    def self.save_review(row, attributes)
      DB[:submissions].where(id: row[:id]).update(attributes.merge(reviewed_at: Time.now.utc))
    end
  end
end
