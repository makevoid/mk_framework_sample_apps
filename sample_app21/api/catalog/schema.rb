# frozen_string_literal: true

module SampleApp21
  module Catalog
    SCHEMAS = {
      suppliers: { name: String, contact: String, lead_days: Integer },
      materials: { name: String, sku: String, unit: String, reorder_point: Integer },
      stock_lots: { name: String, material_id: Integer, supplier_id: Integer, quantity: Integer, reserved: Integer },
      products: { name: String, sku: String, description: String },
      components: { product_id: Integer, material_id: Integer, quantity: Integer },
      workstations: { name: String, description: String, status: String },
      work_orders: { name: String, product_id: Integer, quantity: Integer, due_on: String },
      reservations: { work_order_id: Integer, stock_lot_id: Integer, quantity: Integer, status: String },
      operations: { work_order_id: Integer, workstation_id: Integer, name: String, position: Integer },
      production_runs: { work_order_id: Integer, operation_id: Integer, quantity: Integer, notes: String },
      quality_checks: { work_order_id: Integer, result: String, notes: String },
      shipments: { work_order_id: Integer, name: String, quantity: Integer },
      audit_events: { name: String, entity: String, entity_id: Integer, details: String }
    }.freeze
    MODELS = {
      suppliers: Supplier,
      materials: Material,
      stock_lots: StockLot,
      products: Product,
      components: Component,
      workstations: Workstation,
      work_orders: WorkOrder,
      reservations: Reservation,
      operations: Operation,
      production_runs: ProductionRun,
      quality_checks: QualityCheck,
      shipments: Shipment,
      audit_events: AuditEvent
    }.freeze
  end
end
