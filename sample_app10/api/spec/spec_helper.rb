# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp10::DB, File.join(SampleApp10::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp10

RSpec.configure do |config|
  config.after(:suite) { SampleApp10::DB.disconnect }
end
