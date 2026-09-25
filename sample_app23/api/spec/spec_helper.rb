# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp23::DB, File.join(SampleApp23::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp23
RSpec.configure do |config|
  config.before do
    Catalog::MODELS.keys.reverse.each do |table|
      DB[table].delete
    end
  end
  config.after(:suite) { SampleApp23::DB.disconnect }
end
