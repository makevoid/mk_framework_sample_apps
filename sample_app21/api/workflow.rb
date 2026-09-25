# frozen_string_literal: true

module SampleApp21
  module Workflow
    def self.find(table, id)
      DB[table][id: id] or raise MK::NotFound, "Missing #{table} record"
    end

    def self.change(table, record, values)
      DB[table].where(id: record[:id]).update(values.merge(version: record[:version] + 1, updated_at: Time.now.utc))
    end

    def self.insert(table, values)
      Catalog::MODELS.fetch(table).create(values).values
    end

    def self.require_state(record, expected)
      raise MK::Conflict, "Expected #{expected}; this record is #{record[:status]}" unless record[:status] == expected
    end

    ACTIONS = { 'receive_stock': :receive_stock, 'reserve': :reserve, 'cancel_order': :cancel_order, 'start_operation': :start_operation, 'finish_operation': :finish_operation,
                'quality_check': :quality_check, 'ship': :ship }.freeze
    INPUT = { action: String, id: Integer, material_id: Integer, supplier_id: Integer, quantity: Integer, name: String, notes: String, result: String }.freeze

    def self.perform(request)
      input = request.input.permit(**INPUT)
      action = input.fetch(:action) { raise MK::BadRequest, 'Choose an action' }
      method = ACTIONS[action.to_sym] or raise MK::BadRequest, 'Unknown workspace action'
      record = Catalog.transaction do
        result = public_send(method, input)
        log(action, result, input)
        result
      end
      { record: record, message: "#{action.tr('_', ' ').capitalize} completed" }
    end

    def self.log(action, record, input)
      insert(:audit_events, name: action.tr('_', ' '), entity: 'production',
                            entity_id: record[:id], details: JSON.generate(input.reject { |key, _| key == :notes }))
    end
  end
end

require_relative 'workflow/planning'
require_relative 'workflow/execution'
require_relative 'workflow/quality'
require_relative 'workflow/dashboard'
require_relative 'workflow/guards'
