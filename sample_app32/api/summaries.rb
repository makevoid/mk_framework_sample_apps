# frozen_string_literal: true

module SampleApp32
  module Summaries
    def self.scope(input)
      project = Catalog.find(:projects, input[:id])
      Catalog.version!(project, input)
      protocol = Catalog.find(:survey_protocols, input[:protocol_id])
      Validation.same_project!(protocol, project[:id])
      Catalog.integer!(input[:year], 2000, 2100, 'Summary year')
      Validation.enum!(input[:season], Validation::SEASONS, 'season label')
      visits = Catalog.rows(:visits, project_id: project[:id], protocol_id: protocol[:id], kind: 'survey', season: input[:season])
                      .select { |visit| visit[:date].start_with?("#{input[:year]}-") }
      raise MK::Conflict, 'There are no matching standardized survey visits.' if visits.empty?
      raise MK::Conflict, 'A summary supports at most 250 visits.' if visits.length > 250

      [project, protocol, visits]
    end

    def self.preserve(input)
      project, protocol, visits = scope(input)
      sources = visits.map { |visit| visit_source(visit) }
      manifest = { project: project, protocol: protocol, year: input[:year], season: input[:season], sources: sources,
                   summary: aggregate(sources), taxa: Catalog.rows(:taxon_labels, project_id: project[:id]) }
      text = JSON.generate(Output.json(manifest))
      record = SummarySnapshot.create(project_id: project[:id], protocol_id: protocol[:id], year: input[:year], season: input[:season],
                                      title: input[:title], manifest: text, fingerprint: Digest::SHA256.hexdigest(text)).values
      Catalog.touch(project[:id])
      record
    end

    def self.visit_source(visit)
      effort = DB[:effort_records][visit_id: visit[:id]]
      raise MK::Conflict, "Record survey effort for #{visit[:title]} before summarizing." unless effort

      records = Catalog.rows(:encounters, visit_id: visit[:id])
      raise MK::Conflict, 'A summary supports at most 500 records per visit.' if records.length > 500

      groups = Catalog.rows(:duplicate_groups, visit_id: visit[:id]).map { |group| group.merge(members: Duplicates.members(group[:id])) }
      omitted = Duplicates.excluded(visit[:id])
      { visit: visit, effort: effort, duplicate_groups: groups,
        encounters: records.map { |record| { record: record, identification: Evidence.state(record), contributes: !omitted.include?(record[:id]) } } }
    end

    def self.counts(records)
      counts = records.map { |entry| entry[:record][:count] }
      known = counts.compact
      { records: records.length, known_count_records: known.length, unknown_count_records: counts.count(nil),
        zero_count_records: counts.count(0), individuals: known.empty? ? nil : known.sum }
    end

    def self.aggregate(sources)
      entries = sources.flat_map { |source| source[:encounters] }.select { |entry| entry[:contributes] }
      effort_summary(sources).merge(sites: site_summary(sources, entries), taxa: taxon_summary(entries), totals: counts(entries),
                                    source_records: sources.sum { |source| source[:encounters].length },
                                    duplicate_reports_excluded: sources.sum { |source| source[:encounters].length } - entries.length,
                                    unresolved_records: entries.count { |entry| !entry[:identification][:taxon] })
    end

    def self.taxon_summary(entries)
      groups = entries.group_by { |entry| entry[:identification][:taxon]&.fetch(:id) }
      groups.map { |id, rows| counts(rows).merge(taxon: id && rows.first[:identification][:taxon]) }
    end

    def self.effort_summary(sources)
      { visits: sources.length, active_minutes: sources.sum { |source| source[:effort][:active_minutes] },
        observer_minutes: sources.sum { |source| source[:effort][:active_minutes] * source[:effort][:observer_count] },
        distance_m: sources.sum { |source| source[:effort][:distance_m] } }
    end

    def self.site_summary(sources, entries)
      sites = sources.flat_map { |source| JSON.parse(source[:visit][:location_manifest], symbolize_names: true) }.uniq { |site| site[:id] }
      sites.filter_map do |site|
        visits = sources.select { |source| Validation.ids(source[:effort][:covered_sites], 1, 12).include?(site[:id]) }
        next if visits.empty?

        counts(entries.select { |entry| entry[:record][:site_id] == site[:id] }).merge(site: site, visits: visits.length)
      end
    end

    def self.compare(first, second)
      raise MK::Conflict, 'Compare summaries from the same project and exact protocol.' unless first.values_at(:project_id,
                                                                                                               :protocol_id) == second.values_at(:project_id, :protocol_id)

      { first: first, second: second, first_data: JSON.parse(first[:manifest]), second_data: JSON.parse(second[:manifest]) }
    end
  end
end
