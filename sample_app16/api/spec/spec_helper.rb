# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp16::DB, File.join(SampleApp16::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp16

RSpec.configure do |config|
  config.after(:suite) { SampleApp16::DB.disconnect }
end
