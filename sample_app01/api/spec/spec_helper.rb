# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp1::DB, File.join(SampleApp1::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp1

RSpec.configure do |config|
  config.after(:suite) { SampleApp1::DB.disconnect }
end
