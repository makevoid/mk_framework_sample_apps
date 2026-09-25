# frozen_string_literal: true

require 'date'
module SampleApp17
  # Tracks group expenses, participant shares, and reimbursements.
  module Ledger
    CURRENCIES = %w[CHF EUR USD GBP].freeze
    CATEGORIES = %w[food stay transport activities supplies other].freeze
    def self.id(request) = Integer(request.path_params.fetch(:id))

    def self.text(value, min=1, max=200)
      raise MK::ValidationError, "Enter text of #{min}–#{max} characters" unless value.is_a?(String) && (min..max).cover?(value.strip.length)

      value.strip
    end

    def self.cents(value, zero: false)
      raise MK::ValidationError, 'Use integer cents within 0.01–1,000,000.00' unless value.is_a?(Integer) && (zero ? 0 : 1) <= value && value <= 100_000_000

      value
    end

    def self.date(value)
      raise MK::ValidationError, 'Use YYYY-MM-DD' unless value.is_a?(String) && /\A\d{4}-\d{2}-\d{2}\z/.match?(value)

      Date.iso8601(value)
    rescue ArgumentError
      raise MK::ValidationError, 'Choose a valid date'
    end

    def self.group(request, key)
      user = Auth.require_user!(request)
      DB[:groups][id: key, user_id: user[:id]] || (raise MK::NotFound, 'Group not found')
    end

    def self.parent_key(request, input) = request.path_params[:group_id] ? Integer(request.path_params[:group_id]) : input[:group_id]

    def self.person(key, parent)
      DB[:participants][id: key, group_id: parent[:id]] || (raise MK::ValidationError, 'Choose a participant from this group')
    end

    def self.groups(request)
      user = Auth.require_user!(request)
      ds = DB[:groups].where(user_id: user[:id])
      page = request.page
      { groups: ds.order(Sequel.desc(:id)).limit(page[:limit], page[:offset]).all.map do |x|
        x.merge(total_cents: DB[:expenses].where(group_id: x[:id]).sum(:amount_cents) || 0, people: DB[:participants].where(group_id: x[:id]).count)
      end, total: ds.count }
    end

    def self.expense(row)
      row.merge(shares: DB[:shares].where(expense_id: row[:id]).order(:participant_id).all)
    end

    def self.show(request)
      DB.transaction { summary(group(request, id(request))) }
    end
  end
end

require_relative 'ledger/balances'
require_relative 'ledger/groups'
require_relative 'ledger/participants'
require_relative 'ledger/expenses'
require_relative 'ledger/shares'
require_relative 'ledger/reimbursements'
