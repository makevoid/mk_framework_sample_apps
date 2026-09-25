# frozen_string_literal: true

require_relative '../auth'
require 'json'
module SampleApp16
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    EVENTS = [
      ['Build something together.', 'An evening for curious minds. Meet local makers, trade ideas, and turn a little spark into something real. ' \
         'All experience levels belong here.', 'Werkhalle, Zurich', 'code', 'technology', 'Creative coding lab',
       'A hands-on exploration of playful interfaces. Bring a laptop; leave with a tiny interactive experiment.', 'Mika Chen',
       'Creative technologist exploring the places where code meets everyday life.'],

      ['Fix it. Keep it. Love it.', 'A community repair café for the things you are not ready to give up on. Learn with patient makers over coffee and conversation.',
       'Atelier West, Zurich', 'repair', 'repair', 'Small electronics, second lives',
       'Diagnose a simple circuit, learn the basics of safe repair and see what is worth keeping.', 'Noor Berger',
       'Repair educator and advocate for making the most of what we already own.'],

      ['Your next move.', 'Put your phone away and pull up a chair. Modern board games, friendly introductions and a table for every ' \
        'kind of player.', 'Clubraum, Zurich', 'games', 'games', 'Tabletop discoveries',
       'Learn a new cooperative game with a host, then settle in for a relaxed evening of play.', 'Eli Fischer',
       'Game host who believes a shared table is the best way to meet a city.']
    ].freeze

    def self.run
      DB.transaction do
        users = seed_users
        return unless DB[:events].empty?

        seed_events(users)
      end
    end

    def self.seed_users
      users = {}
      [['organizer', 'Mika / Assembly', 'organizer164778', 'organizer'], ['member', 'Alex Rivera', 'member164778', 'member'],
       ['admin', 'Assembly Admin', 'admin164778', 'admin']].each do |name, label, password, role|
        email = "#{name}@assembly.test"
        users[name] =
          DB[:users][email: email]&.fetch(:id) || DB[:users].insert(name: label, email: email, password_hash: Auth.hash_password(password), role: role, created_at: Time.now.utc)
      end
      users
    end

    def self.seed_events(users)
      now = Time.now.utc
      day = Time.utc(now.year, now.month, now.day) + 86_400 + 18 * 3600
      EVENTS.each_with_index { |record, i| seed_event(record, i, users, now, day) }
    end

    def self.seed_event(record, index, users, now, day)
      title, desc, venue, image, tag, session, agenda, speaker, bio = record
      key = DB[:events].insert(title: title, description: desc, venue: venue, image_url: image, tags_json: JSON.generate([tag]), status: 'published', version: 1,
                               user_id: users['organizer'],

                               created_at: now, updated_at: now)
      person = DB[:speakers].insert(event_id: key, name: speaker, bio: bio)
      start = day + index * 3 * 86_400
      DB[:workshops].insert(event_id: key, speaker_id: person, title: session, agenda: agenda, starts_at: start, ends_at: start + 7200, capacity: [24, 12, 16][index], version: 1)
      return unless index.zero?

      DB[:workshops].insert(event_id: key, speaker_id: person, title: 'Show, tell & connect',
                            agenda: 'Share a work in progress, ask a good question, or simply listen. Everyone gets a little time in the spotlight.',
                            starts_at: start + 7200, ends_at: start + 10_800, capacity: 40, version: 1)
    end
  end
end
