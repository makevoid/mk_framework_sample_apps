# frozen_string_literal: true

module SampleApp32
  module Duplicates
    def self.active_groups(visit_id)
      DB[:duplicate_groups].where(visit_id: visit_id, status: 'active').order(:id).all
    end

    def self.members(group_id) = Catalog.rows(:duplicate_members, group_id: group_id).map { |row| row[:encounter_id] }

    def self.excluded(visit_id)
      active_groups(visit_id).flat_map { |group| members(group[:id]) - [group[:canonical_encounter_id]] }
    end

    def self.combine(input)
      visit = Catalog.find(:visits, input[:id])
      Catalog.version!(visit, input)
      Catalog.version!(Catalog.find(:projects, visit[:project_id]), version: input[:project_version])
      ids = Validation.ids(input[:members], 2, 20)
      raise MK::BadRequest, 'Choose one of the source records as canonical.' unless ids.include?(input[:canonical_encounter_id])

      available!(ids, visit[:id])
      create_group(visit, input, ids)
    end

    def self.available!(ids, visit_id)
      encounters = ids.map { |id| Catalog.find(:encounters, id) }
      raise MK::Conflict, 'Duplicates must be reports from the same visit.' unless encounters.all? { |row| row[:visit_id] == visit_id }

      occupied = active_groups(visit_id).flat_map { |group| members(group[:id]) }
      raise MK::Conflict, 'A source record already belongs to an active duplicate group.' unless (occupied & ids).empty?
    end

    def self.create_group(visit, input, ids)
      group = DuplicateGroup.create(visit_id: visit[:id], canonical_encounter_id: input[:canonical_encounter_id], reason: input[:reason])
      ids.each { |id| DuplicateMember.create(group_id: group.id, encounter_id: id) }
      Visit[visit[:id]].update(version: visit[:version] + 1)
      Catalog.touch(visit[:project_id])
      group.values
    end

    def self.reverse(input)
      group = Catalog.find(:duplicate_groups, input[:id])
      Catalog.version!(group, input)
      raise MK::Conflict, 'This duplicate decision is already reversed.' unless group[:status] == 'active'

      record = DuplicateGroup[group[:id]].update(status: 'reversed', version: group[:version] + 1).values
      visit = Visit[group[:visit_id]]
      visit.update(version: visit.version + 1)
      Catalog.touch(visit.project_id)
      record
    end
  end
end
