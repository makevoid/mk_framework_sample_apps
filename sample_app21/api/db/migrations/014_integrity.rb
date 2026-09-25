# frozen_string_literal: true

Sequel.migration do
  up do
    run "CREATE UNIQUE INDEX one_running_operation_per_station ON operations(workstation_id) WHERE status = 'running'"
  end
  down do
    run 'DROP INDEX one_running_operation_per_station'
  end
end
