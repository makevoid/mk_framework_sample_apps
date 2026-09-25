# frozen_string_literal: true

module SampleApp21
  class WorkOrdersCreateController < MK::Controller
    route do |r|
      Catalog.create(r, WorkOrder, :work_orders)
    end
  end
end
