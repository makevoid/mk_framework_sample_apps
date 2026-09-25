# frozen_string_literal: true

require_relative '../app'
module SampleApp21
  module Seeds
    def self.run
      DB.transaction(mode: :immediate) do
        return unless Catalog::MODELS.values.all?(&:empty?)

        materials = seed_materials
        products = seed_products(materials)
        orders = seed_orders(products)
        Workflow.reserve(id: orders.first.id)
        AuditEvent.create(name: 'Material plan reserved', entity: 'work_orders', entity_id: orders.first.id, details: 'Illustrative fixtures created by explicit db:seed')
      end
    end

    def self.seed_materials
      supplier = Supplier.create(name: 'Northline Materials', contact: 'Local demo supplier', lead_days: 5)
      timber = Material.create(name: 'Ash timber blanks', sku: 'MAT-ASH', unit: 'pieces', reorder_point: 20)
      hardware = Material.create(name: 'Brass fasteners', sku: 'MAT-BRS', unit: 'pieces', reorder_point: 40)
      finish = Material.create(name: 'Natural finishing oil', sku: 'MAT-OIL', unit: 'ml', reorder_point: 500)
      StockLot.create(name: 'ASH-0913-A', material_id: timber.id, supplier_id: supplier.id, quantity: 80)
      StockLot.create(name: 'BRS-0913-A', material_id: hardware.id, supplier_id: supplier.id, quantity: 200)
      StockLot.create(name: 'OIL-0913-A', material_id: finish.id, supplier_id: supplier.id, quantity: 300)
      [timber, hardware, finish]
    end

    def self.seed_products(materials)
      timber, hardware, finish = materials
      bench = Product.create(name: 'Arc desk organizer', sku: 'ARC-01', description: 'An ash and brass organizer, made in considered small batches.')
      stand = Product.create(name: 'Fold reading stand', sku: 'FLD-02', description: 'A compact timber stand for books and working notes.')
      Component.create(product_id: bench.id, material_id: timber.id, quantity: 2)
      Component.create(product_id: bench.id, material_id: hardware.id, quantity: 4)
      Component.create(product_id: stand.id, material_id: timber.id, quantity: 3)
      Component.create(product_id: stand.id, material_id: finish.id, quantity: 25)
      [bench, stand]
    end

    def self.seed_orders(products)
      cut = Workstation.create(name: '01 / Cutting bench', description: 'Measure and cut timber components.')
      assembly = Workstation.create(name: '02 / Assembly', description: 'Fit, fasten and finish.')
      first = WorkOrder.create(name: 'September / Arc edition', product_id: products.first.id, quantity: 12, due_on: Date.today + 5)
      second = WorkOrder.create(name: 'Reading room / Fold', product_id: products.last.id, quantity: 8, due_on: Date.today + 9)
      [first, second].each do |order|
        Operation.create(work_order_id: order.id, workstation_id: cut.id, name: 'Cut & prepare', position: 1)
        Operation.create(work_order_id: order.id, workstation_id: assembly.id, name: 'Assemble & finish', position: 2)
      end
      [first, second]
    end
  end
end
