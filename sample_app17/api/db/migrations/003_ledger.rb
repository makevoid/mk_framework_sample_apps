# frozen_string_literal: true

groups_changes = proc do
  add_foreign_key :user_id, :users, null: false, on_delete: :restrict
  add_column :image_url, String, null: false, default: 'coast'
  add_column :version, Integer, null: false, default: 1
end

participants_schema = proc do
  primary_key :id
  foreign_key :group_id, :groups, null: false, on_delete: :cascade
  String :name, null: false
  unique [:group_id, :name]
end

expenses_schema = proc do
  primary_key :id
  foreign_key :group_id, :groups, null: false, on_delete: :cascade
  foreign_key :payer_id, :participants, null: false, on_delete: :restrict
  String :description, null: false
  String :category, null: false
  String :split_mode, null: false
  String :receipt_url, null: false, default: ''
  Integer :amount_cents, null: false
  Integer :version, null: false, default: 1
  Date :date, null: false
  check(Sequel.lit('amount_cents > 0'))
end

shares_schema = proc do
  primary_key :id
  foreign_key :expense_id, :expenses, null: false, on_delete: :cascade
  foreign_key :participant_id, :participants, null: false, on_delete: :restrict
  Integer :amount_cents, null: false
  unique [:expense_id, :participant_id]
  check { amount_cents >= 0 }
end

reimbursements_schema = proc do
  primary_key :id
  foreign_key :group_id, :groups, null: false, on_delete: :cascade
  foreign_key :from_id, :participants, null: false, on_delete: :restrict
  foreign_key :to_id, :participants, null: false, on_delete: :restrict
  Integer :amount_cents, null: false
  Date :date, null: false
  String :note, null: false, default: ''
  check(Sequel.lit('amount_cents > 0'))
  check { from_id != to_id }
end

Sequel.migration do
  change do
    alter_table(:groups, &groups_changes)
    create_table(:participants, &participants_schema)
    create_table(:expenses, &expenses_schema)
    create_table(:shares, &shares_schema)
    create_table(:reimbursements, &reimbursements_schema)
  end
end
