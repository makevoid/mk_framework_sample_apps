# frozen_string_literal: true

module SampleApp9
  # Sequel model and validation rules for reservation records.
  class Reservation < Sequel::Model(DB[:reservations])
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, update: nil
    def validate
      super
      validates_presence [:vehicle_id, :reference, :name, :email, :phone]
      validates_max_length 120, :name
      validates_max_length 254, :email
      validates_max_length 40, :phone
      errors.add(:email, 'must be a valid email address') unless /\A[^\s@]+@[^\s@]+\.[^\s@]+\z/.match?(email.to_s)
      errors.add(:phone, 'must contain 7–15 digits') unless /\A[+()0-9 .-]+\z/.match?(phone.to_s) && (7..15).cover?(phone.to_s.gsub(/\D/, '').length)
    end
  end
end
