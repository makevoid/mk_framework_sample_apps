# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp4::DB, File.join(SampleApp4::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp4

RSpec.configure do |config|
  config.after(:suite) { SampleApp4::DB.disconnect }
end
