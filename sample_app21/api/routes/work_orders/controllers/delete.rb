# frozen_string_literal: true

module SampleApp21
  class WorkOrdersDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, WorkOrder, :work_orders)
    end
  end
end
