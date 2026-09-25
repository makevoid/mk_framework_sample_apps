# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.dashboard
      low = DB[:materials].all.filter_map do |material|
        available = DB[:stock_lots].where(material_id: material[:id]).sum(Sequel[:quantity] - Sequel[:reserved]) || 0
        { id: material[:id], name: material[:name], status: "#{available} #{material[:unit]} available" } if available < material[:reorder_point]
      end
      { metrics: [
        { name: 'Open work orders', value: DB[:work_orders].exclude(status: %w[cancelled shipped]).count },
        { name: 'Running operations', value: DB[:operations].where(status: 'running').count },
        { name: 'Quality queue', value: DB[:work_orders].where(status: %w[quality blocked]).count },
        { name: 'Materials to reorder', value: low.length }
      ], attention: low.first(12), activity: DB[:audit_events].reverse_order(:id).limit(12).all }
    end
  end
end
