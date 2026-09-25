# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Expenses operations for ledger.
  module Ledger
    def self.write_expense(request, create: false)
      input = request.input.permit(group_id: Integer, payer_id: Integer, description: String, category: String, date: String, amount_cents: Integer,
                                   split_mode: String, participant_ids: Array, shares: Array, receipt_url: String, version: Integer)
      DB.transaction(mode: :immediate) do
        old, parent = expense_context(request, input, create)
        values = old.merge(input.to_h)
        amount = cents(values[:amount_cents])
        person(values[:payer_id], parent)
        shares = expense_shares(values.fetch(:split_mode, 'equal'), input, parent, amount)
        attrs = expense_attributes(values, parent, amount).merge(version: create ? 1 : old[:version] + 1)
        { expense: store_expense(old, attrs, shares, create) }
      end
    end

    def self.expense_context(request, input, create)
      old = create ? {} : (DB[:expenses][id: id(request)] || (raise MK::NotFound))
      parent = group(request, create ? parent_key(request, input) : old[:group_id])
      raise MK::Conflict, 'Expense changed. Reload before saving.' if !create && input[:version] != old[:version]

      [old, parent]
    end

    def self.expense_shares(mode, input, parent, amount)
      raise MK::ValidationError, 'Choose equal or custom shares' unless %w[equal custom].include?(mode)

      mode == 'equal' ? equal_shares(input[:participant_ids], parent, amount) : custom_shares(input[:shares], parent, amount)
    end

    def self.expense_attributes(values, parent, amount)
      category = values.fetch(:category, 'other')
      raise MK::ValidationError, 'Choose a known category' unless CATEGORIES.include?(category)

      receipt = values.fetch(:receipt_url, '')
      validate_receipt!(receipt, parent)
      { group_id: parent[:id], payer_id: values[:payer_id], description: text(values[:description], 2, 200), category: category, date: date(values[:date].to_s),
        amount_cents: amount, split_mode: values.fetch(:split_mode, 'equal'), receipt_url: receipt }
    end

    def self.validate_receipt!(receipt, parent)
      return if receipt.empty? || (receipt.start_with?('/uploads/') && DB[:uploads][id: receipt.delete_prefix('/uploads/'), user_id: parent[:user_id]])

      raise MK::ValidationError, 'Upload a receipt owned by your account'
    end

    def self.store_expense(old, attrs, shares, create)
      key = create ? DB[:expenses].insert(attrs) : old[:id]
      DB[:expenses].where(id: key).update(attrs) unless create
      DB[:shares].where(expense_id: key).delete
      shares.each { |share| DB[:shares].insert(share.merge(expense_id: key)) }
      expense(DB[:expenses][id: key])
    end

    def self.delete_expense(request)
      DB.transaction(mode: :immediate) do
        row = DB[:expenses][id: id(request)] or raise MK::NotFound
        group(request, row[:group_id])
        DB[:shares].where(expense_id: row[:id]).delete
        DB[:expenses].where(id: row[:id]).delete
        { deleted: true }
      end
    end
  end
end
