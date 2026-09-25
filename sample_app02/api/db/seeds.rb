# frozen_string_literal: true

require 'json'
require 'date'

module SampleApp2
  if Todo.count.positive?
    puts 'Existing records found; seed left the database unchanged.'
  else
    records = JSON.parse(File.read(File.join(__dir__, 'seeds.json')))
    DB.transaction do
      rituals = records.map { |attributes| Todo.create(attributes) }
      monday = Date.today - ((Date.today.wday + 6) % 7)
      rituals.reject(&:completed).each_with_index do |ritual, index|
        (monday..Date.today).each_with_index do |day, offset|
          Checkin.create(todo_id: ritual.id, day: day.iso8601) if (offset + index).even?
        end
      end
    end
    puts "Seeded #{records.length} todo records."
  end
end
