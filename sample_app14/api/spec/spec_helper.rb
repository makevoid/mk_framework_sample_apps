# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp14::DB, File.join(SampleApp14::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp14

RSpec.configure do |config|
  config.after(:suite) { SampleApp14::DB.disconnect }
end
