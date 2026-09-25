# frozen_string_literal: true

module SampleApp21
  class WorkOrdersIndexController < MK::Controller
    route do |r|
      Catalog.index(r, WorkOrder, :work_orders)
    end
  end
end
