# frozen_string_literal: true

module SampleApp21
  class WorkOrdersShowController < MK::Controller
    route do |r|
      Catalog.show(r, WorkOrder, :work_orders)
    end
  end
end
