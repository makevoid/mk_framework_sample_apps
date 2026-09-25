# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.start_operation(input)
      operation = find(:operations, input[:id])
      require_state(operation, 'pending')
      order = find(:work_orders, operation[:work_order_id])
      ready_operation(operation, order)
      change(:operations, operation, status: 'running')
      change(:work_orders, order, status: 'in_progress')
      find(:operations, operation[:id])
    end

    def self.finish_operation(input)
      operation = find(:operations, input[:id])
      require_state(operation, 'running')
      order = find(:work_orders, operation[:work_order_id])
      run = insert(:production_runs, work_order_id: order[:id], operation_id: operation[:id], quantity: order[:quantity], notes: input[:notes].to_s)
      change(:operations, operation, status: 'completed')
      complete_production(order) if DB[:operations].where(work_order_id: order[:id]).exclude(status: 'completed').empty?
      run
    end

    def self.complete_production(order)
      DB[:reservations].where(work_order_id: order[:id], status: 'reserved').all.each do |reservation|
        lot = find(:stock_lots, reservation[:stock_lot_id])
        change(:stock_lots, lot, quantity: lot[:quantity] - reservation[:quantity], reserved: lot[:reserved] - reservation[:quantity])
        change(:reservations, reservation, status: 'consumed')
      end
      change(:work_orders, order, status: 'quality')
    end
  end
end
