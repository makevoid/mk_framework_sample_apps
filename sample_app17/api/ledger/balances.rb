# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Balances operations for ledger.
  module Ledger
    def self.summary(parent)
      people = DB[:participants].where(group_id: parent[:id]).order(:id).all
      expenses = DB[:expenses].where(group_id: parent[:id]).order(Sequel.desc(:date), Sequel.desc(:id)).all.map { |row| expense(row) }
      payments = DB[:reimbursements].where(group_id: parent[:id]).order(Sequel.desc(:date), Sequel.desc(:id)).all
      balances = people.map { |person| participant_balance(person, expenses, payments) }
      { group: parent, participants: people, expenses: expenses, reimbursements: payments, balances: balances,
        suggestions: settlement_suggestions(balances), total_cents: expenses.sum { |row| row[:amount_cents] }, categories: category_totals(expenses) }
    end

    def self.participant_balance(person, expenses, payments)
      paid = participant_total(expenses, :payer_id, person[:id])
      share = participant_total(expenses.flat_map { |row| row[:shares] }, :participant_id, person[:id])
      sent = participant_total(payments, :from_id, person[:id])
      received = participant_total(payments, :to_id, person[:id])
      person.merge(paid_cents: paid, share_cents: share, sent_cents: sent, received_cents: received, balance_cents: paid - share + sent - received)
    end

    def self.settlement_suggestions(balances)
      # Stable participant-ID order makes suggestions reproducible.
      creditors = balances.select { |row| row[:balance_cents].positive? }.map { |row| [row[:id], row[:balance_cents]] }
      debtors = balances.select { |row| row[:balance_cents].negative? }.map { |row| [row[:id], -row[:balance_cents]] }
      debtors.flat_map { |debtor| creditors.filter_map { |creditor| settlement(debtor, creditor) } }
    end

    def self.settlement(debtor, creditor)
      amount = [debtor[1], creditor[1]].min
      return if amount.zero?

      debtor[1] -= amount
      creditor[1] -= amount
      { id: "#{debtor[0]}-#{creditor[0]}", from_id: debtor[0], to_id: creditor[0], amount_cents: amount }
    end

    def self.category_totals(expenses)
      CATEGORIES.map do |category|
        matching = expenses.select { |row| row[:category] == category }
        { id: category, name: category, amount_cents: matching.sum { |row| row[:amount_cents] } }
      end
    end

    def self.participant_total(rows, field, person_id)
      rows.select { |row| row[field] == person_id }.sum { |row| row[:amount_cents] }
    end
  end
end
