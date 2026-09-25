# frozen_string_literal: true

module SampleApp22
  class PageSlot < Sequel::Model(DB[:page_slots])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true, force: true
  end
end
