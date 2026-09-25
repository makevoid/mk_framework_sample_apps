# frozen_string_literal: true

module SampleApp33
  module Validation
    def self.enum!(value, values, label)
      raise MK::BadRequest, "Choose a valid #{label}: #{values.join(', ')}." unless values.include?(value)
    end

    def self.profile(text)
      begin
        values = JSON.parse(text.to_s)
      rescue JSON::ParserError
        raise MK::BadRequest, 'A daily profile is a JSON array of 24 whole energy amounts.'
      end
      raise MK::BadRequest, 'A daily profile needs exactly 24 hourly values.' unless values.is_a?(Array) && values.length == 24

      values.each { |value| Catalog.integer!(value, 0, 1_000_000, 'Hourly energy') }
      values
    end

    def self.guard(table, input, old = nil)
      identity!(table, input, old)
      Catalog.find(:scenario_revisions, input[:revision_id]) if input[:revision_id]
      if [:neighborhoods, :scenario_revisions, :generators, :supply_profiles, :loads].include?(table)
        source!(table, input, old)
      else
        configuration!(table, input)
      end
    end

    def self.source!(table, input, old)
      case table
      when :scenario_revisions then Catalog.find(:neighborhoods, input[:neighborhood_id])
      when :generators then generator!(input, old)
      when :supply_profiles
        Catalog.find(:generators, input[:generator_id])
        profile(input[:units])
      when :loads then load!(input, old)
      end
    end

    def self.configuration!(table, input)
      case table
      when :task_windows then task!(input)
      when :battery_definitions then battery!(input)
      when :dispatch_policies then policy!(input)
      when :battery_schedules then schedule!(input)
      end
    end

    def self.identity!(table, input, old)
      return unless old

      fixed = [:neighborhood_id, :revision_id, :generator_id, :load_id]
      fixed += [:key, :kind] if [:generators, :loads].include?(table)
      raise MK::Conflict, 'Parent relationships and energy-source identities stay fixed.' if fixed.any? { |key| input[key] != old[key] }
    end

    def self.key!(key)
      return if key.is_a?(String) && key.match?(/\A[a-z][a-z0-9_-]{0,31}\z/)

      raise MK::BadRequest, 'Keys use 1–32 lowercase letters, digits, underscores or hyphens, starting with a letter.'
    end

    def self.generator!(input, old)
      key!(input[:key])
      enum!(input[:kind], ['solar', 'wind'], 'generator kind')
      raise MK::Conflict, 'A scenario supports at most eight generators.' if !old && DB[:generators].where(revision_id: input[:revision_id]).count >= 8
    end

    def self.load!(input, old)
      key!(input[:key])
      enum!(input[:kind], ['fixed', 'flexible'], 'load kind')
      Catalog.integer!(input[:priority], 1, 100, 'Load priority')
      if input[:kind] == 'fixed'
        profile(input[:units])
      elsif !input[:units].nil?
        raise MK::BadRequest, 'Flexible loads use task windows, not a fixed hourly profile.'
      end
      raise MK::Conflict, 'A scenario supports at most twelve loads.' if !old && DB[:loads].where(revision_id: input[:revision_id]).count >= 12
    end

    def self.task!(input)
      load = Catalog.find(:loads, input[:load_id])
      raise MK::Conflict, 'A task window belongs to a flexible load.' unless load[:kind] == 'flexible'

      Catalog.integer!(input[:earliest], 0, 23, 'Earliest hour')
      Catalog.integer!(input[:latest], input[:earliest], 23, 'Deadline hour')
      Catalog.integer!(input[:scheduled_start], input[:earliest], input[:latest], 'Scheduled start inside the window')
      Catalog.integer!(input[:energy_units], 1, 1_000_000, 'Task energy')
    end

    def self.battery!(input)
      Catalog.integer!(input[:capacity], 1, 1_000_000, 'Battery capacity')
      Catalog.integer!(input[:initial_units], 0, input[:capacity], 'Initial storage')
      [:charge_limit, :discharge_limit].each { |key| Catalog.integer!(input[key], 0, 1_000_000, key.to_s.tr('_', ' ')) }
      [:charge_efficiency, :discharge_efficiency].each { |key| Catalog.integer!(input[key], 1, 100, key.to_s.tr('_', ' ')) }
      policy = DB[:dispatch_policies][revision_id: input[:revision_id]]
      raise MK::Conflict, 'The reserve cannot exceed the proposed battery capacity.' if policy && policy[:minimum_reserve] > input[:capacity]
    end

    def self.policy!(input)
      battery = DB[:battery_definitions][revision_id: input[:revision_id]]
      raise MK::Conflict, 'Configure the battery before its dispatch policy.' unless battery

      Catalog.integer!(input[:minimum_reserve], 0, battery[:capacity], 'Minimum storage reserve')
    end

    def self.schedule!(input)
      Catalog.integer!(input[:interval], 0, 23, 'Override hour')
      enum!(input[:mode], ['charge', 'discharge', 'idle'], 'battery action')
      Catalog.integer!(input[:units], input[:mode] == 'idle' ? 0 : 1, input[:mode] == 'idle' ? 0 : 1_000_000, 'Override units')
      battery = DB[:battery_definitions][revision_id: input[:revision_id]]
      raise MK::Conflict, 'Configure the battery before adding an override.' unless battery

      limit = { 'charge' => battery[:charge_limit], 'discharge' => battery[:discharge_limit], 'idle' => 0 }.fetch(input[:mode])
      raise MK::Conflict, 'The override exceeds the configured hourly battery limit.' if input[:units] > limit
    end
  end
end
