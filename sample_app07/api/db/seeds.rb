# frozen_string_literal: true

require 'json'

module SampleApp7
  if Card.count.positive?
    puts 'Existing records found; seed left the database unchanged.'
  else
    records = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    DB.transaction do
      records.each { |attributes| Card.create(attributes) }
    end
    puts "Seeded #{records.length} card records."
  end
end
