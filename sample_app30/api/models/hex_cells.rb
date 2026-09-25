# frozen_string_literal: true

module SampleApp30
  class HexCell < Sequel::Model(DB[:hex_cells])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
  end
end
