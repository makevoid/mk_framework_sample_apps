# frozen_string_literal: true

module SampleApp26
  module Amendment
    TABLES = { 'score' => :score_entries, 'observation' => :observations, 'turn' => :turn_events }.freeze

    def self.value!(input, session)
      value = input[:value].to_s
      raise MK::BadRequest, 'An amendment needs a replacement value.' if value.strip.empty?
      return value unless input[:kind] == 'score'
      raise MK::BadRequest, 'A score correction must be a whole integer.' unless value.match?(/\A-?\d+\z/)

      Manifest.score!(session, value.to_i)
      value
    end

    def self.append(input)
      session = Catalog.find(:sessions, input[:id])
      Catalog.version!(session, input)
      table = TABLES[input[:kind]] or raise MK::BadRequest, 'Amend a score, observation or turn note.'
      original = Catalog.find(table, input[:record_id])
      raise MK::BadRequest, 'The original record belongs to another session.' unless original[:session_id] == session[:id]

      value = value!(input, session)
      record = SessionAmendment.create(input.slice(:kind, :record_id, :reason, :author).merge(session_id: session[:id], value: value)).values
      SessionFlow.touch(session)
      record
    end

    def self.effective(records, amendments, kind, field)
      records.map do |record|
        changes = amendments.select { |a| a[:kind] == kind && a[:record_id] == record[:id] }
        value = changes.last ? changes.last[:value] : record[field]
        value = value.to_i if kind == 'score'
        record.merge(effective: value, amendments: changes)
      end
    end

    def self.record(session)
      scope = { session_id: session[:id] }
      amendments = DB[:session_amendments].where(scope).order(:id).all
      { seats: DB[:seats].where(scope).order(:position).all,
        turns: effective(DB[:turn_events].where(scope).order(:number).all, amendments, 'turn', :notes),
        scores: effective(DB[:score_entries].where(scope).order(:id).all, amendments, 'score', :value),
        observations: effective(DB[:observations].where(scope).order(:id).all, amendments, 'observation', :text),
        amendments: amendments }
    end
  end
end
