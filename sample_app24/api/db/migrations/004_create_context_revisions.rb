# frozen_string_literal: true

Sequel.migration do
  change do
    create_table(:context_revisions) do
      primary_key :id
      foreign_key :context_id, :contexts, null: false
      Integer :number, null: false
      String :name, null: false
      String :kind, null: false
      String :description, text: true, null: false
      String :dating, null: false
      String :reason, null: false
      unique [:context_id, :number]
      DateTime :created_at, null: false
    end
  end
end
