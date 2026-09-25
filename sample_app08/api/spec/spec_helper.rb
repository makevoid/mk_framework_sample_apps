# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp8::DB, File.join(SampleApp8::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp8

RSpec.configure do |config|
  config.after(:suite) { SampleApp8::DB.disconnect }
end
