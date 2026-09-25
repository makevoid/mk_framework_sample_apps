# frozen_string_literal: true

require 'json'
require 'date'

module SampleApp5
  if Card.count.positive?
    puts 'Existing records found; seed left the database unchanged.'
  else
    records = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    DB.transaction do
      records.each do |attributes|
        offset = attributes.delete('day_offset')
        attributes['due_on'] = (Date.today + offset).iso8601 unless offset.nil?
        Card.create(attributes)
      end
    end
    puts "Seeded #{records.length} card records."
  end
end
