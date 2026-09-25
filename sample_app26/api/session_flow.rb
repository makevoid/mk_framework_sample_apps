# frozen_string_literal: true

require 'time'
module SampleApp26
  module SessionFlow
    INPUT = { action: String, id: Integer, version: Integer, game_id: Integer, ruleset_revision_id: Integer,
              prototype_id: Integer, scenario_id: Integer, scenario_version: Integer, seat_id: Integer, question_id: Integer,
              title: String, components: String, names: String, notes: String, text: String,
              move: String, score: Integer, kind: String, record_id: Integer, value: String, reason: String, author: String }.freeze
    ACTIONS = [:freeze_prototype, :start_session, :turn, :score, :observe, :close, :amend].freeze

    def self.perform(request)
      input = Catalog.bounded(request.input.permit(**INPUT))
      action = input[:action].to_s.to_sym
      raise MK::BadRequest, 'Choose a Playtest action.' unless ACTIONS.include?(action)

      Catalog.transaction { { record: public_send(action, input) } }
    end

    def self.freeze_prototype(input) = Manifest.freeze(input)
    def self.amend(input) = Amendment.append(input)

    def self.player_names(text, count)
      names = Catalog.array(text)
      valid = names.length == count && names.all? { |name| name.is_a?(String) && !name.strip.empty? && name.length <= 100 }
      raise MK::BadRequest, "Enter exactly #{count} player names, each at most 100 characters." unless valid

      names
    end

    def self.start_session(input)
      prototype = Catalog.find(:prototype_manifests, input[:prototype_id])
      scenario = Catalog.find(:scenarios, input[:scenario_id])
      Catalog.version!(scenario, { version: input[:scenario_version] })
      setup = Manifest.setup(prototype, scenario)
      names = player_names(input[:names], scenario[:seat_count])
      session = Session.create(input.slice(:prototype_id, :scenario_id, :title).merge(setup: JSON.generate(Output.json(setup))))
      names.each_with_index { |name, index| Seat.create(session_id: session.id, position: index + 1, name: name) }
      session.values
    end

    def self.open_session(input)
      session = Catalog.find(:sessions, input[:id])
      Catalog.version!(session, input)
      raise MK::Conflict, 'This session is closed. Append an amendment to preserve the original result.' unless session[:status] == 'open'

      session
    end

    def self.seat!(session, id)
      seat = Catalog.find(:seats, id)
      raise MK::BadRequest, 'Choose a seat from this session.' unless seat[:session_id] == session[:id]

      seat
    end

    def self.touch(session)
      Session[session[:id]].update(version: session[:version] + 1)
    end

    def self.turn(input)
      session = open_session(input)
      seat!(session, input[:seat_id])
      number = DB[:turn_events].where(session_id: session[:id]).max(:number).to_i + 1
      record = TurnEvent.create(session_id: session[:id], seat_id: input[:seat_id], number: number, action: input[:move], notes: input[:notes]).values
      touch(session)
      record
    end

    def self.score(input)
      session = open_session(input)
      seat!(session, input[:seat_id])
      Manifest.score!(session, input[:score])
      record = ScoreEntry.create(session_id: session[:id], seat_id: input[:seat_id], value: input[:score], notes: input[:notes]).values
      touch(session)
      record
    end

    def self.observe(input)
      session = open_session(input)
      questions = JSON.parse(session[:setup])['questions']
      raise MK::BadRequest, 'Choose a question frozen into this session.' unless questions.any? { |q| q['id'] == input[:question_id] }

      record = Observation.create(session_id: session[:id], question_id: input[:question_id], text: input[:text]).values
      touch(session)
      record
    end

    def self.complete!(session, data)
      raise MK::Conflict, 'Record at least one turn before closing.' if data[:turns].empty?
      raise MK::Conflict, 'Record one score for every seat before closing.' unless data[:scores].length == data[:seats].length

      required = JSON.parse(session[:setup])['questions'].select { |q| q['required'] }.map { |q| q['id'] }
      missing = required - data[:observations].map { |o| o[:question_id] }
      raise MK::Conflict, 'Answer every required frozen test question before closing.' unless missing.empty?
    end

    def self.close(input)
      session = open_session(input)
      data = Amendment.record(session)
      complete!(session, data)
      Session[session[:id]].update(status: 'closed', closed_at: Time.now.utc, version: session[:version] + 1,
                                   closure: JSON.generate(Output.json(data))).values
    end
  end
end
