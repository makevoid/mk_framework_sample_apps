# frozen_string_literal: true

ENV['RACK_ENV'] = 'test'
require 'rspec'
require 'rack/test'
require 'rack/builder'
require 'json'
require_relative '../database'
Sequel::Migrator.run(SampleApp21::DB, File.join(SampleApp21::ROOT, 'db/migrations'))
require_relative '../app'

include SampleApp21

RSpec.configure do |config|
  config.before do
    [:audit_events, :shipments, :quality_checks, :production_runs, :operations, :reservations, :work_orders, :workstations, :components, :products, :stock_lots, :materials,
     :suppliers].each do |table|
      DB[table].delete
    end
  end
  config.after(:suite) { SampleApp21::DB.disconnect }
end
