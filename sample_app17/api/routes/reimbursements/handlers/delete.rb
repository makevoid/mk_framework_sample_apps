# frozen_string_literal: true

module SampleApp17
  # Formats delete responses for reimbursements.
  class ReimbursementsDeleteHandler < MK::Handler
    handler do |r|
      Output.json(model)
    end
  end
end
