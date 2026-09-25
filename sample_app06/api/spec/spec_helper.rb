# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require 'webmock/rspec'
WebMock.disable_net_connect!
ENV['OPENWEATHERMAP_API_KEY'] = 'test-weather-key'
require_relative '../database'
Sequel::Migrator.run(SampleApp6::DB, File.join(SampleApp6::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp6

RSpec.configure do |config|
  config.after(:suite) { SampleApp6::DB.disconnect }
end
