# frozen_string_literal: true

require_relative '../app'
module SampleApp19
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    def self.run
      DB.transaction do
        seed_user
        seed_entries
        seed_collections
      end
    end

    def self.seed_user
      return if DB[:users][email: 'observer@nightarchive.test']

      DB[:users].insert(name: 'Robin Vale', email: 'observer@nightarchive.test', password_hash: Auth.hash_password('observe197001'), role: 'member',
                        created_at: Time.now.utc)
    end

    def self.seed_entries
      path = File.join(ROOT, 'db/apod-seed.json')
      return unless File.file?(path)

      JSON.parse(File.read(path)).each do |row|
        day = Date.iso8601(row.fetch('date'))
        DB[:entries].insert(NASA.normalize(row, day, day)) unless DB[:entries][date: day]
      end
    end

    def self.seed_collections
      user = DB[:users][email: 'observer@nightarchive.test'][:id]
      return unless DB[:collections].where(user_id: user).empty?

      key = DB[:collections].insert(user_id: user, name: 'Things that make us look up', description: 'A few reminders of the scale and beauty beyond our little planet.')
      DB[:entries].order(:date).all.each { |entry| DB[:saved_entries].insert(collection_id: key, entry_id: entry[:id], notes: 'Saved for a quiet evening of reading.') }
      DB[:collections].insert(user_id: user, name: 'The next clear night', description: 'Ideas and references for future observing sessions.')
      DB[:observations].insert(user_id: user, title: 'First light, last blue', date: Date.today - 2, equipment: '8 × 42 binoculars',
                               conditions: 'Clear, light haze near the horizon',
                               notes: 'Waited for my eyes to adjust. A lovely reminder that you do not need much equipment to begin.')
    end
  end
end
