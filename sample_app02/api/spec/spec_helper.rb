# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp2::DB, File.join(SampleApp2::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp2

RSpec.configure do |config|
  config.after(:suite) { SampleApp2::DB.disconnect }
end
