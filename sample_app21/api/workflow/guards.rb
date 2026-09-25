# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.guard(resource, values, record, deleting: false)
      case resource
      when :workstations then guard_workstation(values, record)
      when :work_orders then guard_order(values, record)
      when :operations then guard_operation(values, record)
      when :components then guard_recipe(values, record)
      when :materials then guard_material(values, record) if record
      end
    end

    def self.guard_workstation(values, record)
      raise MK::BadRequest, 'Status must be ready or maintenance' unless %w[ready maintenance].include?(values[:status] || 'ready')
      return unless record && DB[:operations].where(workstation_id: record[:id], status: 'running').count.positive?

      raise MK::Conflict, 'A running workstation cannot be changed'
    end

    def self.guard_order(values, record)
      return unless record

      require_state(record, 'draft')
      return if values[:product_id] == record[:product_id] || DB[:operations].where(work_order_id: record[:id]).empty?

      raise MK::Conflict, 'Remove operations before changing the product'
    end

    def self.guard_operation(values, record)
      require_state(find(:work_orders, values[:work_order_id]), 'draft')
      return unless record && record[:work_order_id] != values[:work_order_id]

      raise MK::Conflict, 'Operations cannot move between work orders'
    end

    def self.guard_recipe(values, record)
      products = [values[:product_id], record && record[:product_id]].compact
      return if DB[:work_orders].where(product_id: products).exclude(status: %w[draft cancelled shipped]).empty?

      raise MK::Conflict, 'Recipes are locked while production is active'
    end

    def self.guard_material(values, record)
      return if values[:unit] == record[:unit] || DB[:stock_lots].where(material_id: record[:id]).empty?

      raise MK::Conflict, 'Units cannot change after stock has been received'
    end

    def self.ready_operation(operation, order)
      raise MK::Conflict, 'Reserve materials before starting' unless %w[reserved in_progress].include?(order[:status])

      earlier = DB[:operations].where(work_order_id: order[:id]).where { position < operation[:position] }.exclude(status: 'completed')
      raise MK::Conflict, 'Complete earlier operations first' unless earlier.empty?

      workstation = find(:workstations, operation[:workstation_id])
      require_state(workstation, 'ready')
      raise MK::Conflict, 'This workstation is occupied' unless DB[:operations].where(workstation_id: workstation[:id], status: 'running').empty?
    end
  end
end
