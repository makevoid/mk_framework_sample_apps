# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp18::DB, File.join(SampleApp18::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp18

RSpec.configure do |config|
  config.after(:suite) { SampleApp18::DB.disconnect }
end
