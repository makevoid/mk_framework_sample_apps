# frozen_string_literal: true

module SampleApp33
  class BatteryFlow
    def initialize(manifest, opening, generation, demand)
      @battery = manifest[:battery]
      @reserve = manifest[:dispatch][:minimum_reserve]
      @opening = opening
      @generation = generation
      @demand = demand
      @flow = { mode: 'idle', charge_input: 0, charged: 0, discharged: 0, discharge_output: 0, loss: 0, closing: opening }
    end

    def resolve(schedule, number)
      schedule ? manual(schedule) : automatic
      @flow
    rescue MK::Conflict => err
      raise MK::Conflict, "Hour #{number.to_s.rjust(2, '0')}: #{err.message}"
    end

    def automatic
      if @generation >= @demand
        amount = [@generation - @demand, @battery[:charge_limit], gross(@battery[:capacity] - @opening, @battery[:charge_efficiency])].min
        amount = 0 if (amount * @battery[:charge_efficiency] / 100).zero?
        charge(amount)
      else
        amount = [@battery[:discharge_limit], [@opening - @reserve, 0].max, gross(@demand - @generation, @battery[:discharge_efficiency])].min
        amount = 0 if (amount * @battery[:discharge_efficiency] / 100).zero?
        discharge(amount)
      end
      @flow[:explanation] = if @flow[:mode] == 'idle'
                              'Automatic: no usable storage transfer; serve available generation and curtail the remainder.'
                            else
                              "Automatic #{@flow[:mode]}: serve the requested loads first, respect reserve and hourly limits, round conversion output down."
                            end
    end

    def manual(schedule)
      case schedule[:mode]
      when 'charge' then manual_charge(schedule[:units])
      when 'discharge' then manual_discharge(schedule[:units])
      when 'idle' then @flow[:mode] = 'idle'
      end
      @flow[:explanation] = "Manual #{schedule[:mode]} override: #{schedule[:units]} gross units. Unused supply is explicitly curtailed; no opposite battery action occurs."
    end

    def manual_charge(amount)
      raise MK::Conflict, 'Charging would exceed the surplus generation after requested loads.' if amount > [@generation - @demand, 0].max
      raise MK::Conflict, 'Charging exceeds the hourly input limit.' if amount > @battery[:charge_limit]

      stored = amount * @battery[:charge_efficiency] / 100
      raise MK::Conflict, 'Charging must store at least one whole unit and fit the remaining battery capacity.' unless stored.positive? && @opening + stored <= @battery[:capacity]

      charge(amount)
    end

    def manual_discharge(amount)
      raise MK::Conflict, 'Discharging would exceed stored energy above the minimum reserve.' if amount > [@opening - @reserve, 0].max
      raise MK::Conflict, 'Discharging exceeds the hourly withdrawal limit.' if amount > @battery[:discharge_limit]

      discharge(amount)
    end

    def charge(amount)
      stored = amount * @battery[:charge_efficiency] / 100
      @flow.merge!(mode: amount.positive? ? 'charge' : 'idle', charge_input: amount, charged: stored, loss: amount - stored, closing: @opening + stored)
    end

    def discharge(amount)
      output = amount * @battery[:discharge_efficiency] / 100
      @flow.merge!(mode: amount.positive? ? 'discharge' : 'idle', discharged: amount, discharge_output: output, loss: amount - output, closing: @opening - amount)
    end

    def gross(units, efficiency) = (units * 100 + efficiency - 1) / efficiency
  end
end
