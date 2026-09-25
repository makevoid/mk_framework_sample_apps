# frozen_string_literal: true

module SampleApp33
  class DispatchPoliciesCreateController < MK::Controller
    route do |r|
      Catalog.create(r, :dispatch_policies)
    end
  end
end
