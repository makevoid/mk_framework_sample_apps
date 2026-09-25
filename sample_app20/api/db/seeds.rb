# frozen_string_literal: true

require_relative '../app'
module SampleApp20
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    RECORDS_1 = ['Turns toward the window. Rotate a little when checking the soil.', 'Loves the gentle light by the frosted window.',
                 'A new leaf is slowly unfurling.'].freeze

    def self.run
      DB.transaction do
        seed_user
        seed_plants
      end
    end

    def self.seed_user
      return if DB[:users][email: 'keeper@fieldwork.test']

      DB[:users].insert(name: 'Ellis Green', email: 'keeper@fieldwork.test', password_hash: Auth.hash_password('garden208112'), role: 'member', created_at: Time.now.utc)
    end

    def self.seed_plants
      user = DB[:users][email: 'keeper@fieldwork.test'][:id]
      return unless DB[:plants].where(user_id: user).empty?

      [['Milo', 'Monstera deliciosa', 'Living room', 'monstera', 7, 30], ['Frida', 'Nephrolepis exaltata', 'Bathroom', 'fern', 4, 21],
       ['Ruby', 'Ficus elastica', 'Studio', 'rubber', 10, 30]].each_with_index { |record, i| seed_plant(record, i, user) }
    end

    def self.seed_plant(record, index, user)
      name, species, location, image, water, feed = record
      key = DB[:plants].insert(user_id: user, name: name, species: species, location: location, light: 'bright_indirect', image_url: image, acquired_on: Date.today - 80,
                               water_every: water, feed_every: feed, notes: RECORDS_1[index])
      DB[:care_logs].insert(plant_id: key, kind: 'water', date: Date.today - [8, 2, 5][index], notes: 'Checked the soil before watering.')
      DB[:care_logs].insert(plant_id: key, kind: 'feed', date: Date.today - [32, 10, 15][index])
      DB[:growth_entries].insert(plant_id: key, title: 'Settling into a new home', date: Date.today - 70, notes: 'Found a good spot with gentle, indirect light.',
                                 height_cm: [65, 30, 85][index])
      DB[:growth_entries].insert(plant_id: key, title: 'A little more room to grow', date: Date.today - 5, notes: 'Healthy new growth this month.',
                                 height_cm: [74, 34, 92][index])
    end
  end
end
