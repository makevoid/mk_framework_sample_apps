# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp12::DB, File.join(SampleApp12::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp12

RSpec.configure do |config|
  config.after(:suite) { SampleApp12::DB.disconnect }
end
