# frozen_string_literal: true

require_relative '../app'
module SampleApp13
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    PLACES = [
      ['The Common Table', 'cafes', 47.3781, 8.5265, 'cafe', ['Wi-Fi', 'Power outlets', 'Outdoor seating'],
       'A sunny corner for a slow coffee and a good idea. Communal oak tables, generous daylight, and a quiet upstairs nook.'],
      ['Sihl Reading Room', 'study-spaces', 47.3727, 8.5291, 'library', ['Wi-Fi', 'Quiet space', 'Step-free entry'],
       'A calm place to get lost in a book or finally finish that project. Long reading tables look out onto the river.'],
      ['Werkstatt West', 'makerspaces', 47.3876, 8.5194, 'workshop', ['Tools available', 'Power outlets', 'Step-free entry'],
       'Bring your half-finished idea. Shared benches, thoughtful tools and a friendly community of people who like making things.'],
      ['Second Life Repair', 'repair-shops', 47.3805, 8.5343, 'workshop', ['Tools available', 'Step-free entry'],
       'A small neighborhood workshop helping everyday electronics find their next chapter. Drop in for hands-on repair sessions.'],
      ['Atelier Coffee', 'cafes', 47.3684, 8.5414, 'cafe', ['Wi-Fi', 'Power outlets'],
       'Excellent light, small-batch coffee and room to think. A compact cafe tucked into a quiet side street.'],
      ['Limmat Study House', 'study-spaces', 47.3834, 8.5402, 'library', ['Wi-Fi', 'Quiet space', 'Power outlets'],
       'A bright community study room with individual desks and a shared reference library. Ideal for an unhurried afternoon.']
    ].freeze

    def self.run
      DB.transaction do
        seed_users
        Directory::AMENITIES.each { |name| DB[:amenities].insert(name: name) unless DB[:amenities][name: name] }
        seed_places
      end
    end

    def self.seed_users
      [['Nora Frei', 'contributor@pinpoint.test', 'member133445', 'member'],
       ['Directory editor', 'admin@pinpoint.test', 'admin133445', 'admin']].each do |name, email, password, role|
        DB[:users].insert(name: name, email: email, password_hash: Auth.hash_password(password), role: role, created_at: Time.now.utc) unless DB[:users][email: email]
      end
    end

    def self.seed_places
      rows = PLACES
      rows.each { |record| seed_place(record) }
    end

    def self.seed_place(record)
      name, category, lat, lng, photo, amenities, description = record
      return if Place[name: name]

      place = Place.create(name: name, description: "#{description} Fictional demo venue; coordinates and opening notes are illustrative.", category: category, latitude: lat,
                           longitude: lng, opening_notes: 'Monday–Friday 09:00–18:00. Saturday 10:00–16:00. Demo hours; verify before visiting.',
                           accessibility: 'Ground-floor entrance. Contact the venue about individual access needs. Demo information.',
                           photos_json: JSON.generate([photo]), visible: true, version: 1)
      amenities.each { |amenity| DB[:place_amenities].insert(place_id: place.id, amenity_id: DB[:amenities][name: amenity][:id]) }
    end
  end
end
