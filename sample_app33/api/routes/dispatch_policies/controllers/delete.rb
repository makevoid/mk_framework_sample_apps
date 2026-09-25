# frozen_string_literal: true

module SampleApp33
  class DispatchPoliciesDeleteController < MK::Controller
    route do |r|
      Catalog.delete(r, :dispatch_policies)
    end
  end
end
