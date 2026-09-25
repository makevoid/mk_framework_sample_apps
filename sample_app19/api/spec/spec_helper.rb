# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp19::DB, File.join(SampleApp19::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp19

RSpec.configure do |config|
  config.after(:suite) { SampleApp19::DB.disconnect }
end
