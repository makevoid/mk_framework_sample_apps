# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp17::DB, File.join(SampleApp17::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp17

RSpec.configure do |config|
  config.after(:suite) { SampleApp17::DB.disconnect }
end
