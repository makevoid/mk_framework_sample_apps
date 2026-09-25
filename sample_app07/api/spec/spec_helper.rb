# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp7::DB, File.join(SampleApp7::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp7

RSpec.configure do |config|
  config.after(:suite) { SampleApp7::DB.disconnect }
end
