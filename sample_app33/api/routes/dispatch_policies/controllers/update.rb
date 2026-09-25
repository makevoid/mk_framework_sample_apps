# frozen_string_literal: true

module SampleApp33
  class DispatchPoliciesUpdateController < MK::Controller
    route do |r|
      Catalog.update(r, :dispatch_policies)
    end
  end
end
