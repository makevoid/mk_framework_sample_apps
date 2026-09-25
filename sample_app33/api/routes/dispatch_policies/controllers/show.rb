# frozen_string_literal: true

module SampleApp33
  class DispatchPoliciesShowController < MK::Controller
    route do |r|
      Catalog.show(r, :dispatch_policies)
    end
  end
end
