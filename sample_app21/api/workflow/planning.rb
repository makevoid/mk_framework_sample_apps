# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.receive_stock(input)
      find(:materials, input[:material_id])
      find(:suppliers, input[:supplier_id])
      insert(:stock_lots, name: input[:name], material_id: input[:material_id], supplier_id: input[:supplier_id], quantity: input[:quantity], reserved: 0)
    end

    def self.reserve(input)
      order = find(:work_orders, input[:id])
      require_state(order, 'draft')
      components = DB[:components].where(product_id: order[:product_id]).order(:id).all
      raise MK::Conflict, 'Add a recipe before reserving materials' if components.empty?
      raise MK::Conflict, 'Add at least one operation before reserving' if DB[:operations].where(work_order_id: order[:id]).empty?

      components.each { |component| allocate_component(order, component) }
      change(:work_orders, order, status: 'reserved')
      find(:work_orders, order[:id])
    end

    def self.allocate_component(order, component)
      remaining = component[:quantity] * order[:quantity]
      DB[:stock_lots].where(material_id: component[:material_id]).order(:id).all.each do |lot|
        allocation = [remaining, lot[:quantity] - lot[:reserved]].min
        next unless allocation.positive?

        insert(:reservations, work_order_id: order[:id], stock_lot_id: lot[:id], quantity: allocation, status: 'reserved')
        change(:stock_lots, lot, reserved: lot[:reserved] + allocation)
        remaining -= allocation
        break if remaining.zero?
      end
      raise MK::Conflict, "Insufficient #{find(:materials, component[:material_id])[:name]}: missing #{remaining}" if remaining.positive?
    end

    def self.cancel_order(input)
      order = find(:work_orders, input[:id])
      raise MK::Conflict, 'Only draft or reserved orders can be cancelled' unless %w[draft reserved].include?(order[:status])

      DB[:reservations].where(work_order_id: order[:id], status: 'reserved').all.each do |reservation|
        lot = find(:stock_lots, reservation[:stock_lot_id])
        change(:stock_lots, lot, reserved: lot[:reserved] - reservation[:quantity])
        change(:reservations, reservation, status: 'released')
      end
      change(:work_orders, order, status: 'cancelled')
      find(:work_orders, order[:id])
    end
  end
end
