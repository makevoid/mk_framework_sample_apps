# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp31::DB, File.join(SampleApp31::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp31
RSpec.configure do |config|
  config.before do
    MODELS.keys.reverse_each { |table| DB[table].delete }
    DB[:sqlite_sequence].delete
  end
  config.after(:suite) { DB.disconnect }
end
