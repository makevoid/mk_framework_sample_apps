# frozen_string_literal: true

require_relative '../app'
module SampleApp14
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    RESOURCES = [["The Assembly Room",
                  "A bright room for bold conversations. Bring the team, spread out your ideas and make something happen.",
                  "meeting",
                  6,
                  "Whiteboard · 4K display · Wi-Fi · Step-free access",
                  "meeting"],
                 ["Sound Booth 01",
                  "A sound-treated room for your next conversation, recording or voiceover. Ready to plug in and press record.",
                  "podcast",
                  2,
                  "Two microphones · Headphones · Audio interface",
                  "podcast"],
                 ["Daylight Studio",
                  "Your blank canvas. Beautiful north-facing windows, paper backdrops and plenty of room to experiment.",
                  "photo",
                  8,
                  "Backdrop system · Reflectors · Changing area",
                  "hero"],
                 ["Camera Kit 01",
                  "A versatile mirrorless camera and tripod kit for portraits, product shoots and documenting your next idea.",
                  "equipment",
                  1,
                  "Camera · 24–70 mm lens · Tripod · Two batteries",
                  "camera"]].freeze

    def self.run
      DB.transaction do
        seed_users
        seed_resources
        seed_calendar
      end
    end

    def self.seed_users
      [['admin', 'Studio desk', 'admin144556', 'admin'], ['member', 'Alex Morgan', 'member144556', 'member']].each do |slug, name, password, role|
        unless DB[:users][email: "#{slug}@studio.test"]
          DB[:users].insert(name: name, email: "#{slug}@studio.test", password_hash: Auth.hash_password(password), role: role, created_at: Time.now.utc)
        end
      end
    end

    def self.seed_resources
      rows = RESOURCES
      rows.each { |record| seed_resource(record) }
    end

    def self.seed_calendar
      day = Booking::ZONE.to_local(Time.now.utc).to_date + 1
      day += 1 while day.sunday?
      unless DB[:bookings].any?
        DB[:bookings].insert(resource_id: DB[:resources][name: 'The Assembly Room'][:id], user_id: DB[:users][email: 'member@studio.test'][:id],
                             starts_at: Booking.local_time(day, 660),

                             ends_at: Booking.local_time(day, 720), purpose: 'Weekly design session', status: 'confirmed', created_at: Time.now.utc)
      end
      return if DB[:blocks].any?

      DB[:blocks].insert(resource_id: DB[:resources][name: 'Sound Booth 01'][:id], starts_at: Booking.local_time(day, 840), ends_at: Booking.local_time(day, 900),
                         reason: 'Microphone check')
    end

    def self.seed_resource(record)
      name, description, kind, capacity, amenities, image = record
      return if DB[:resources][name: name]

      key = DB[:resources].insert(name: name, description: description, kind: kind, capacity: capacity, amenities: amenities, image_url: image, active: true, version: 1,
                                  created_at: Time.now.utc,

                                  updated_at: Time.now.utc)
      (1..6).each { |weekday| DB[:opening_hours].insert(resource_id: key, weekday: weekday, opens: weekday == 6 ? 600 : 480, closes: weekday == 6 ? 960 : 1200) }
    end
  end
end
