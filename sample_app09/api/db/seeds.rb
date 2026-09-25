# frozen_string_literal: true

require 'json'

module SampleApp9
  if Vehicle.count.positive?
    puts 'Existing records found; seed left the database unchanged.'
  else
    records = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    DB.transaction do
      records.each { |attributes| Vehicle.create(attributes) }
    end
    puts "Seeded #{records.length} vehicle records."
  end
end
