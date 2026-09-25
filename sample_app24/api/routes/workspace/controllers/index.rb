# frozen_string_literal: true

module SampleApp24
  class WorkspaceIndexController < MK::Controller
    route do |r|
      FieldRecord.workspace(r)
    end
  end
end
