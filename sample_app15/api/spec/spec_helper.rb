# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp15::DB, File.join(SampleApp15::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp15

RSpec.configure do |config|
  config.after(:suite) { SampleApp15::DB.disconnect }
end
