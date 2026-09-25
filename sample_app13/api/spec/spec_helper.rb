# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp13::DB, File.join(SampleApp13::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp13

RSpec.configure do |config|
  config.after(:suite) { SampleApp13::DB.disconnect }
end
