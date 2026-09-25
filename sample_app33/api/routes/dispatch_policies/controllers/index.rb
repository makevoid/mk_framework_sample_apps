# frozen_string_literal: true

module SampleApp33
  class DispatchPoliciesIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :dispatch_policies)
    end
  end
end
