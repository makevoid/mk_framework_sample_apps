# frozen_string_literal: true

require 'json'

module SampleApp8
  if Product.count.positive?
    puts 'Existing records found; seed left the database unchanged.'
  else
    records = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    DB.transaction do
      records.each { |attributes| Product.create(attributes) }
    end
    puts "Seeded #{records.length} product records."
  end
end
