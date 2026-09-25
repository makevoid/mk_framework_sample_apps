# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp24::DB, File.join(SampleApp24::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp24
RSpec.configure do |config|
  config.before do
    [:archive_snapshots, :review_decisions, :interpretations, :photographs, :find_locations, :finds,
     :equivalence_proposals, :links, :context_revisions, :contexts, :trenches, :sites].each { |table| DB[table].delete }
  end
  config.after(:suite) { SampleApp24::DB.disconnect }
end
