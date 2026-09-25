# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp3::DB, File.join(SampleApp3::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp3

RSpec.configure do |config|
  config.after(:suite) { SampleApp3::DB.disconnect }
end
