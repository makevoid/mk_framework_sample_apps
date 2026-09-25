# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp13
  # Submissions operations for directory.
  module Directory
    def self.submit(request)
      user = Auth.require_user!(request)
      input = request.input.permit(**FIELDS, place_id: Integer, base_version: Integer)
      DB.transaction(mode: :immediate) do
        place = submission_place(input)
        payload = payload!(input, user, place ? JSON.parse(place.photos_json) : [])
        id = DB[:submissions].insert(user_id: user[:id], place_id: place&.id, base_version: place ? place.version : 0,
                                     payload_json: JSON.generate(payload), created_at: Time.now.utc)
        { submission: submission_hash(DB[:submissions][id: id]) }
      end
    end

    def self.submission_place(input)
      return unless input[:place_id]

      place = Place.where(visible: true)[id: input[:place_id]] or raise MK::NotFound
      raise MK::Conflict, 'This place changed. Reload it before suggesting an edit.' if input[:base_version] != place.version

      place
    end

    def self.submission_hash(row)
      row.reject do |key, _|
        [:payload_json, :reviewer_id, :user_id].include?(key)
      end.merge(payload: JSON.parse(row[:payload_json]), contributor: DB[:users][id: row[:user_id]][:name])
    end

    def self.submissions(request)
      user = Auth.require_user!(request)
      scope = user[:role] == 'admin' ? DB[:submissions] : DB[:submissions].where(user_id: user[:id])
      input = request.input.permit(status: String, place_id: [String, Integer])
      scope = scope.where(status: input[:status]) unless input.fetch(:status, '').empty?
      if input[:place_id]
        id = request.input.integer(:place_id, min: 1, max: 1_000_000_000)
        scope = scope.where(place_id: id)
      end
      page = request.page
      { submissions: scope.order(Sequel.desc(:created_at), Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map { |row| submission_hash(row) }, total: scope.count, **page }
    end
  end
end
