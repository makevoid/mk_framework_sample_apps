# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Shares operations for ledger.
  module Ledger
    def self.equal_shares(ids, parent, amount)
      raise MK::ValidationError, 'Select 1–30 distinct people for the split' unless valid_split_ids?(ids)

      ids.each { |key| person(key, parent) }
      ids = ids.sort
      quotient, remainder = amount.divmod(ids.size)
      ids.each_with_index.map { |key, index| { participant_id: key, amount_cents: quotient + (index < remainder ? 1 : 0) } }
    end

    def self.custom_shares(values, parent, amount)
      raise MK::ValidationError, 'Enter 1–30 custom shares' unless values.is_a?(Array) && (1..30).cover?(values.size)

      shares = values.map { |value| custom_share(value, parent) }
      raise MK::ValidationError, 'Custom shares must be distinct and add up exactly to the expense' unless valid_custom_total?(shares, amount)

      shares
    end

    def self.custom_share(value, parent)
      raise MK::ValidationError, 'Invalid share' unless value.is_a?(Hash) && value['participant_id'].is_a?(Integer)

      person(value['participant_id'], parent)
      { participant_id: value['participant_id'], amount_cents: cents(value['amount_cents'], zero: true) }
    end

    def self.valid_split_ids?(ids)
      ids.is_a?(Array) && (1..30).cover?(ids.size) && ids.uniq.size == ids.size && ids.all? { |key| key.is_a?(Integer) }
    end

    def self.valid_custom_total?(shares, amount)
      shares.map { |share| share[:participant_id] }.uniq.size == shares.size && shares.sum { |share| share[:amount_cents] } == amount
    end
  end
end
