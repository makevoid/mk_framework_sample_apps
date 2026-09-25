# frozen_string_literal: true

module SampleApp9
  # Sequel model and validation rules for vehicle records.
  class Vehicle < Sequel::Model(DB[:vehicles])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true

    def validate
      super
      validates_max_length 140, :name
      validates_max_length 10_000, :description
      validates_includes %w[sedan coupe], :body_style
      validates_includes %w[available reserved], :availability
      { year: 2000..2100, mileage_km: 0..1_000_000, price_cents: 0..100_000_000, battery_kwh: 1..300, range_km: 1..2000, dc_charge_kw: 1..1000,
        ac_charge_kw: 1..100, charge_minutes: 1..300, battery_health: 1..100 }.each do |field, range|
        value = self[field]
        errors.add(field, 'is outside the allowed range') unless value.is_a?(Numeric) && range.cover?(value)
      end
      validates_not_null [:name, :description, :body_style, :year, :mileage_km, :price_cents, :battery_kwh, :range_km, :dc_charge_kw, :ac_charge_kw, :charge_minutes,
                          :battery_health, :condition, :image_url]
      validates_presence [:name, :description, :body_style, :condition, :image_url]
    end

    def self.public_attributes_list
      [:id, :name, :description, :body_style, :year, :mileage_km, :price_cents, :battery_kwh, :range_km, :dc_charge_kw, :ac_charge_kw, :charge_minutes, :battery_health,
       :condition, :image_url, :availability, :created_at, :updated_at]
    end
  end
end
