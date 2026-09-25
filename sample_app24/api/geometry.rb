# frozen_string_literal: true

module SampleApp24
  module Geometry
    def self.guard(table, values, old = nil)
      trench!(values, old) if table == :trenches
      context!(values, old) if table == :contexts
    end

    def self.trench!(values, old)
      Catalog.find(:sites, values[:site_id])
      raise MK::Conflict, 'A trench cannot move to another site.' if old && old[:site_id] != values[:site_id]
      raise MK::BadRequest, 'Draw a trench at least 1 m wide and high within the 100 × 70 m site.' unless rectangle?(values)

      return unless old

      context_ids = DB[:contexts].where(trench_id: old[:id]).select(:id)
      DB[:find_locations].where(context_id: context_ids).each { |point| point_in_trench!(point, values) }
    end

    def self.rectangle?(values)
      return false unless finite?(values, [:x, :y, :width, :height])

      horizontal = values[:x] >= 0 && values[:width] >= 1 && values[:x] + values[:width] <= 100
      vertical = values[:y] >= 0 && values[:height] >= 1 && values[:y] + values[:height] <= 70
      horizontal && vertical
    end

    def self.finite?(values, keys)
      keys.all? { |key| values[key].is_a?(Numeric) && values[key].finite? }
    end

    def self.context!(values, old)
      Catalog.find(:trenches, values[:trench_id])
      raise MK::Conflict, 'A context keeps its original trench. Record a new context instead.' if old && old[:trench_id] != values[:trench_id]
      raise MK::BadRequest, 'Choose deposit, cut, structure or natural.' unless ['deposit', 'cut', 'structure', 'natural'].include?(values[:kind])
    end

    def self.point_in_trench!(point, trench)
      valid = finite?(point, [:x, :y, :depth])
      valid &&= point[:x].between?(trench[:x], trench[:x] + trench[:width]) && point[:y].between?(trench[:y], trench[:y] + trench[:height])
      valid &&= point[:depth].between?(0, 100)
      raise MK::BadRequest, 'The find must lie inside its context’s trench, at a depth from 0 to 100 m.' unless valid
    end
  end
end
