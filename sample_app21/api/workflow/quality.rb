# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.quality_check(input)
      order = find(:work_orders, input[:id])
      raise MK::Conflict, 'Complete production before checking quality' unless %w[quality blocked].include?(order[:status])
      raise MK::BadRequest, 'Choose pass or fail' unless %w[pass fail].include?(input[:result])
      raise MK::BadRequest, 'Record the inspection findings' if input[:notes].to_s.strip.empty?

      check = insert(:quality_checks, work_order_id: order[:id], result: input[:result], notes: input[:notes])
      change(:work_orders, order, status: input[:result] == 'pass' ? 'ready' : 'blocked')
      check
    end

    def self.ship(input)
      order = find(:work_orders, input[:id])
      require_state(order, 'ready')
      shipment = insert(:shipments, work_order_id: order[:id], quantity: order[:quantity], name: input[:name])
      change(:work_orders, order, status: 'shipped')
      shipment
    end
  end
end
