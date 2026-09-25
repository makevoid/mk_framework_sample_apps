# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp11::DB, File.join(SampleApp11::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp11

RSpec.configure do |config|
  config.after(:suite) { SampleApp11::DB.disconnect }
end
