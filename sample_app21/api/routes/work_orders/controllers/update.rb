# frozen_string_literal: true

module SampleApp21
  class WorkOrdersUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, WorkOrder, :work_orders)
    end
  end
end
