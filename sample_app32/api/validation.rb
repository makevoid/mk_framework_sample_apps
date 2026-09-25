# frozen_string_literal: true

require 'date'
module SampleApp32
  module Validation
    SEASONS = ['spring', 'summer', 'autumn', 'winter'].freeze
    ASSETS = ['nightjar', 'tawny-owl', 'barn-owl', 'reed-warbler', 'fox', 'deer'].freeze
    def self.enum!(value, choices, label)
      raise MK::BadRequest, "Choose a valid #{label}: #{choices.join(', ')}." unless choices.include?(value)
    end

    def self.ids(text, low = 1, high = 20)
      begin
        ids = JSON.parse(text.to_s)
      rescue JSON::ParserError
        raise MK::BadRequest, 'Choose a JSON array of record IDs.'
      end
      valid = ids.is_a?(Array) && ids.length.between?(low, high) && ids.uniq == ids && ids.all? { |id| positive_id?(id) }
      raise MK::BadRequest, "Choose #{low}–#{high} distinct positive record IDs." unless valid

      ids
    end

    def self.positive_id?(id) = id.is_a?(Integer) && id.positive?

    def self.same_project!(row, project_id)
      raise MK::Conflict, 'Choose a record from this project.' unless row[:project_id] == project_id
    end

    def self.identity!(table, input, old)
      return unless old

      fixed = [:project_id, :visit_id]
      fixed += [:protocol_id, :site_id, :route_id, :kind] if table == :visits
      raise MK::Conflict, 'Parent relationships and visit scope stay fixed.' if fixed.any? { |key| input[key] != old[key] }
    end

    def self.guard(table, input, old = nil)
      identity!(table, input, old)
      Catalog.find(:projects, input[:project_id]) if input[:project_id]
      if [:sites, :route_definitions, :survey_protocols, :taxon_labels].include?(table)
        project_record!(table, input)
      else
        visit_record!(table, input, old)
      end
    end

    def self.project_record!(table, input)
      case table
      when :sites then site!(input)
      when :route_definitions then route!(input)
      when :survey_protocols then protocol!(input)
      when :taxon_labels then taxon!(input)
      end
    end

    def self.visit_record!(table, input, old)
      case table
      when :visits then Visits.validate(input, old)
      when :effort_records then Visits.effort!(input)
      when :encounters then Visits.encounter!(input)
      when :identification_proposals then Identifications.proposal!(input)
      end
    end

    def self.site!(input)
      enum!(input[:habitat], ['meadow', 'marsh', 'woodland', 'lakeside'], 'habitat')
      Catalog.integer!(input[:x], 5, 95, 'Horizontal position')
      Catalog.integer!(input[:y], 5, 95, 'Vertical position')
    end

    def self.route!(input)
      ids(input[:site_ids], 2, 12).each { |id| same_project!(Catalog.find(:sites, id), input[:project_id]) }
    end

    def self.protocol!(input)
      enum!(input[:survey_method], ['fixed', 'route'], 'survey method')
      enum!(input[:target_group], ['birds', 'mammals', 'all'], 'target group')
    end

    def self.taxon!(input)
      enum!(input[:group], ['birds', 'mammals'], 'taxon group')
      enum!(input[:asset_key], ASSETS, 'illustration')
    end

    def self.date!(value)
      raise MK::BadRequest, 'Date uses YYYY-MM-DD, from 2000 through 2100.' unless value.is_a?(String) && value.match?(/\A\d{4}-\d{2}-\d{2}\z/)

      date = Date.iso8601(value)
      raise MK::BadRequest, 'Date uses YYYY-MM-DD, from 2000 through 2100.' unless date.year.between?(2000, 2100)

      date
    rescue Date::Error
      raise MK::BadRequest, 'Choose a valid calendar date.'
    end
  end
end
