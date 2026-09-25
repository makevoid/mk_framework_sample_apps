# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp25::DB, File.join(SampleApp25::ROOT, 'db/migrations'))
require_relative '../app'
include SampleApp25
RSpec.configure do |config|
  config.before do
    [:tree_snapshots, :merge_events, :identity_merge_proposals, :review_decisions, :claim_evidence, :relationship_claims,
     :excerpts, :sources, :participations, :events, :names].each { |table| DB[table].delete }
    DB[:people].update(merged_into_id: nil)
    DB[:people].delete
    DB[:research_trees].delete
  end
  config.after(:suite) { DB.disconnect }
end
