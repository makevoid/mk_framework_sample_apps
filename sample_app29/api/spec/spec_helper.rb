# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp29::DB, File.join(SampleApp29::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp29
RSpec.configure do |config|
  config.before { MODELS.keys.reverse_each { |table| DB[table].delete } }
  config.after(:suite) { DB.disconnect }
end
