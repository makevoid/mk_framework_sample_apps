# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp20::DB, File.join(SampleApp20::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp20

RSpec.configure do |config|
  config.after(:suite) { SampleApp20::DB.disconnect }
end
