# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp22::DB, File.join(SampleApp22::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp22
RSpec.configure do |config|
  config.before do
    [:audit_events, :corrections, :snapshots, :page_slots, :permissions, :media_assets, :findings, :claim_sources, :sources, :claims, :revisions, :stories, :pitches, :sections,
     :editions].each do |table|
      DB[table].delete
    end
  end
  config.after(:suite) { SampleApp22::DB.disconnect }
end
