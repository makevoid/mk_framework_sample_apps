# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp27::DB, File.join(SampleApp27::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp27
RSpec.configure do |config|
  config.before do
    DB[:result_snapshots].update(supersedes_id: nil)
    MODELS.keys.reverse_each { |table| DB[table].delete }
  end
  config.after(:suite) { DB.disconnect }
end
