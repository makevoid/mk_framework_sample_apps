# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp17
  # Groups operations for ledger.
  module Ledger
    def self.write_group(request, create: false)
      user = Auth.require_user!(request)
      input = request.input.permit(name: String, description: String, currency: String, image_url: String, participants: Array, version: Integer)
      DB.transaction(mode: :immediate) do
        old = create ? {} : group(request, id(request))
        raise MK::Conflict, 'Group changed. Reload before saving.' if !create && input[:version] != old[:version]

        attrs = group_attributes(old, input, create)
        key = create ? DB[:groups].insert(attrs.merge(user_id: user[:id], created_at: Time.now.utc)) : old[:id]
        DB[:groups].where(id: key).update(attrs) unless create
        add_initial_participants(key, input.fetch(:participants, [])) if create
        { group: DB[:groups][id: key] }
      end
    end

    def self.group_attributes(old, input, create)
      values = old.merge(input.to_h)
      currency = values.fetch(:currency, 'CHF')
      validate_currency!(currency, old, create)
      image = values.fetch(:image_url, 'coast')
      raise MK::ValidationError, 'Choose a group illustration' unless %w[coast alpine city].include?(image)

      { name: text(values[:name], 2, 100), description: text(values.fetch(:description, ''), 0, 2000), currency: currency, image_url: image,
        updated_at: Time.now.utc, version: create ? 1 : old[:version] + 1 }
    end

    def self.validate_currency!(currency, old, create)
      raise MK::ValidationError, 'Choose CHF, EUR, USD or GBP' unless CURRENCIES.include?(currency)
      return if create || currency == old[:currency]
      return if DB[:expenses].where(group_id: old[:id]).empty? && DB[:reimbursements].where(group_id: old[:id]).empty?

      raise MK::Conflict, 'Currency cannot change after recording transactions'
    end

    def self.add_initial_participants(key, names)
      raise MK::ValidationError, 'Add 2–30 distinct participant names' unless (2..30).cover?(names.size)

      names = names.map { |name| text(name, 1, 60) }
      raise MK::ValidationError, 'Participant names must be distinct' unless names.map(&:downcase).uniq.size == names.size

      names.each { |name| DB[:participants].insert(group_id: key, name: name) }
    end

    def self.delete_group(request)
      DB.transaction(mode: :immediate) do
        parent = group(request, id(request))
        unless DB[:expenses].where(group_id: parent[:id]).empty? && DB[:reimbursements].where(group_id: parent[:id]).empty?
          raise MK::Conflict, 'Remove expenses and reimbursements before deleting the group'
        end

        DB[:participants].where(group_id: parent[:id]).delete
        DB[:groups].where(id: parent[:id]).delete
        { deleted: true }
      end
    end
  end
end
