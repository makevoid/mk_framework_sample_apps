# frozen_string_literal: true

Sequel.migration do
  change do
    create_table :cart_items do
      primary_key :id
      foreign_key :product_id, :products, null: false, unique: true, on_delete: :cascade
      Integer :quantity, null: false
      DateTime :created_at, null: false
      DateTime :updated_at, null: false
      check(Sequel.lit('quantity > 0'))
    end
    create_table :uploads do
      String :id, primary_key: true
      String :content_type, null: false
      column :data, :blob, null: false
    end
  end
end
