# frozen_string_literal: true

require_relative '../auth'
require 'date'
module SampleApp17
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    RECORDS_1 = [['A week by the sea', 'Slow mornings, long lunches, and a little less keeping score.', 'EUR', 'coast'], ['The mountain weekend',
                                                                                                                          'Fresh air and good company.', 'CHF', 'alpine'],

                 ['Our shared place', 'The everyday things we share.', 'CHF', 'city']].freeze

    def self.run
      DB.transaction do
        owner = seed_owner
        return unless DB[:groups].where(user_id: owner).empty?

        seed_groups(owner)
      end
    end

    def self.seed_owner
      email = 'traveler@fairshare.test'
      DB[:users][email: email]&.fetch(:id) || DB[:users].insert(name: 'Alex Morgan', email: email, password_hash: Auth.hash_password('travel175889'), role: 'member',
                                                                created_at: Time.now.utc)
    end

    def self.seed_groups(owner)
      now = Time.now.utc
      RECORDS_1.each_with_index do |record, i|
        seed_group(record, i, owner, now)
      end
    end

    def self.seed_expense(record, index, key, people)
      description, amount, payer, category = record
      expense = DB[:expenses].insert(group_id: key, payer_id: people[payer], description: description, amount_cents: amount, date: Date.today - index,
                                     category: category, split_mode: 'equal',

                                     receipt_url: '', version: 1)
      q, rem = amount.divmod(4)
      people.each_with_index { |person, k| DB[:shares].insert(expense_id: expense, participant_id: person, amount_cents: q + (k < rem ? 1 : 0)) }
    end

    def self.seed_group(record, index, owner, now)
      name, desc, currency, image = record
      key = DB[:groups].insert(name: name, description: desc, currency: currency, image_url: image, user_id: owner, created_at: now, updated_at: now, version: 1)
      people = %w[Alex Jamie Sam Robin].map { |name| DB[:participants].insert(group_id: key, name: name) }
      return unless index.zero?

      [['Our little seaside apartment', 64_000, 0, 'stay'], ['Market haul & a very long lunch', 8650, 1, 'food'], ['Train tickets to the coast', 12_400, 2, 'transport'],
       ['Kayaks for the afternoon', 7200, 3, 'activities']].each_with_index { |record, index| seed_expense(record, index, key, people) }
    end
  end
end
