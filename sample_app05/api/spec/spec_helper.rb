# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp5::DB, File.join(SampleApp5::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp5

RSpec.configure do |config|
  config.after(:suite) { SampleApp5::DB.disconnect }
end
