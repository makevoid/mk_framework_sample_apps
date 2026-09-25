# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :vehicles do
      primary_key :id
      String :name, null: false
      String :description, null: false, text: true
      String :body_style, null: false
      Integer :year, null: false
      Integer :mileage_km, null: false
      Integer :price_cents, null: false
      Float :battery_kwh, null: false
      Integer :range_km, null: false
      Integer :dc_charge_kw, null: false
      Float :ac_charge_kw, null: false
      Integer :charge_minutes, null: false
      Integer :battery_health, null: false
      String :condition, null: false
      String :image_url, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
    end
  end
end
