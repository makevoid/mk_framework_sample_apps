# frozen_string_literal: true

require 'time'
module SampleApp23
  module Operations
    INPUT = { action: String, id: Integer, competition_id: Integer, version: Integer, venue_id: Integer, starts_at: String, ends_at: String,
              home_score: Integer, away_score: Integer, winner_team_id: Integer, reason: String, reviewer: String, submitted_by: String,
              membership_id: Integer, team_order: String }.freeze
    ACTIONS = ['generate', 'publish', 'start_stage', 'reschedule', 'add_lineup', 'remove_lineup', 'kickoff', 'submit_result',
               'confirm_result', 'dispute', 'correct_result', 'advance', 'tie_break', 'approve_review', 'reject_review'].freeze
    def self.run(r)
      input = r.input.permit(**INPUT)
      action = input.delete(:action)
      raise MK::BadRequest, 'Unknown matchday operation.' unless ACTIONS.include?(action)
      input.each_value { |v| raise MK::BadRequest, 'Text is limited to 2000 characters.' if v.is_a?(String) && v.length > 2000 }
      Catalog.transaction { { record: public_send(action, input) } }
    end
    def self.time(value)
      raise MK::BadRequest, 'Use an ISO date and time with timezone.' unless value.to_s.match?(/(?:Z|[+-]\d\d:\d\d)\z/)
      Time.iso8601(value).utc
    rescue ArgumentError
      raise MK::BadRequest, 'Invalid date and time.'
    end
    def self.text!(input, key)
      value = input[key].to_s.strip
      raise MK::BadRequest, "#{key.to_s.tr('_', ' ')} is required." if value.empty?
      value
    end
    def self.audit(id, message, record_id = nil) = ActivityEvent.create(competition_id: id, message: message, record_id: record_id)
    def self.bump(table, record, values)
      Catalog::MODELS.fetch(table)[record[:id]].set(values.merge(version: record[:version] + 1)).save.values
    end
    def self.record(table, input)
      result = Catalog.find(table, input[:id]); Catalog.version!(result, input); result
    end
    def self.active!(competition_id)
      raise MK::Conflict, 'Competition review is pending. Resolve it before continuing.' if Catalog.find(:competitions, competition_id)[:status] == 'review'
    end
    def self.generate(input)
      stage = record(:stages, input)
      raise MK::Conflict, 'Generate the league stage once while it is draft.' unless stage[:kind] == 'league' && stage[:status] == 'draft' && !DB[:fixtures].where(stage_id: stage[:id]).any?
      id = stage[:competition_id]; teams = DB[:teams].where(competition_id: id).order(:id).select_map(:id)
      raise MK::Conflict, 'Enter 4–16 teams before generating the league.' unless (4..16).cover?(teams.length)
      venues = DB[:venues].where(competition_id: id).order(:id).select_map(:id)
      raise MK::Conflict, 'Add at least one venue and its availability.' if venues.empty?
      start = time(input[:starts_at]); teams << nil if teams.length.odd?
      (teams.length - 1).times do |round|
        teams.length.div(2).times do |pair|
          home, away = teams[pair], teams[-pair - 1]
          next unless home && away
          home, away = away, home if round.odd?
          kickoff = start + round * 7 * 86_400 + pair.div(venues.length) * 7200
          Fixture.create(competition_id: id, stage_id: stage[:id], home_team_id: home, away_team_id: away, round: round + 1,
                         venue_id: venues[pair % venues.length], starts_at: kickoff, ends_at: kickoff + 5400)
        end
        teams = [teams.first, teams.last, *teams[1...-1]]
      end
      comp = Catalog.find(:competitions, id); bump(:competitions, comp, status: 'active')
      audit(id, 'Generated deterministic round-robin fixtures', stage[:id]); bump(:stages, stage, {})
    end
    def self.conflicts(fixture)
      errors = []
      windows = DB[:availability_windows].where(venue_id: fixture[:venue_id]).all
      errors << 'Outside venue availability' unless windows.any? { |w| w[:starts_at] <= fixture[:starts_at] && w[:ends_at] >= fixture[:ends_at] }
      DB[:fixtures].where(competition_id: fixture[:competition_id]).exclude(id: fixture[:id]).exclude(status: 'void').each do |other|
        next unless other[:starts_at] < fixture[:ends_at] && other[:ends_at] > fixture[:starts_at]
        errors << "Venue overlaps fixture ##{other[:id]}" if other[:venue_id] == fixture[:venue_id]
        errors << "Team overlaps fixture ##{other[:id]}" unless ([other[:home_team_id], other[:away_team_id]] & [fixture[:home_team_id], fixture[:away_team_id]]).empty?
      end
      errors.concat(dependency_conflicts(fixture))
      errors
    end
    def self.dependency_conflicts(fixture)
      stage = Catalog.find(:stages, fixture[:stage_id])
      return [] unless stage[:kind] == 'knockout'
      previous = if fixture[:round] == 1
                   league = DB[:stages][competition_id: fixture[:competition_id], kind: 'league']
                   DB[:fixtures].where(stage_id: league && league[:id]).exclude(status: 'void').all
                 else
                   DB[:fixtures].where(stage_id: stage[:id], round: fixture[:round] - 1).exclude(status: 'void').all
                 end
      errors = previous.any? { |f| f[:ends_at] > fixture[:starts_at] } ? ['Kickoff must follow every preceding-round fixture.'] : []
      following = DB[:fixtures].where(stage_id: stage[:id], round: fixture[:round] + 1).exclude(status: 'void').all
      errors << 'Final whistle must precede the next knockout round.' if following.any? { |f| f[:starts_at] < fixture[:ends_at] }
      errors
    end
    def self.publish(input)
      stage = record(:stages, input); active!(stage[:competition_id])
      raise MK::Conflict, 'Only a draft league can be published.' unless stage[:kind] == 'league' && stage[:status] == 'draft'
      fixtures = DB[:fixtures].where(stage_id: stage[:id]).all
      raise MK::Conflict, 'Generate fixtures first.' if fixtures.empty?
      issues = fixtures.flat_map { |f| conflicts(f).map { |error| "Fixture ##{f[:id]}: #{error}" } }
      raise MK::Conflict, issues.first(6).join(' · ') unless issues.empty?
      DB[:fixtures].where(stage_id: stage[:id]).update(status: 'scheduled', version: Sequel[:version] + 1)
      audit(stage[:competition_id], 'Published the conflict-free league schedule', stage[:id]); bump(:stages, stage, status: 'published')
    end
    def self.start_stage(input)
      stage = record(:stages, input); active!(stage[:competition_id])
      raise MK::Conflict, 'Publish the stage first.' unless stage[:status] == 'published'
      teams = DB[:teams].where(competition_id: stage[:competition_id]).all
      raise MK::Conflict, 'Every team needs at least one registered player.' unless teams.all? { |team| DB[:memberships].where(team_id: team[:id]).any? }
      audit(stage[:competition_id], 'Stage started; rosters locked', stage[:id]); bump(:stages, stage, status: 'started')
    end
    def self.reschedule(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Only an unstarted fixture can be rescheduled.' unless ['draft', 'scheduled'].include?(fixture[:status])
      venue = Catalog.scoped(:venues, input[:venue_id], fixture[:competition_id])
      values = { venue_id: venue[:id], starts_at: time(input[:starts_at]), ends_at: time(input[:ends_at]) }
      raise MK::BadRequest, 'Final whistle must follow kickoff.' unless values[:ends_at] > values[:starts_at]
      changed = fixture.merge(values)
      issues = conflicts(changed)
      raise MK::Conflict, issues.join(' · ') unless issues.empty? || fixture[:status] == 'draft'
      audit(fixture[:competition_id], 'Rescheduled fixture', fixture[:id]); bump(:fixtures, fixture, values)
    end
    def self.add_lineup(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Lineups freeze at kickoff.' unless ['draft', 'scheduled'].include?(fixture[:status])
      membership = Catalog.scoped(:memberships, input[:membership_id], fixture[:competition_id])
      raise MK::Conflict, 'Player must be registered to one of these teams.' unless [fixture[:home_team_id], fixture[:away_team_id]].include?(membership[:team_id])
      entry = LineupEntry.create(competition_id: fixture[:competition_id], fixture_id: fixture[:id], membership_id: membership[:id]).values
      bump(:fixtures, fixture, {}); entry
    end
    def self.remove_lineup(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Lineups freeze at kickoff.' unless ['draft', 'scheduled'].include?(fixture[:status])
      entry = DB[:lineup_entries][fixture_id: fixture[:id], membership_id: input[:membership_id]] or raise MK::NotFound
      LineupEntry[entry[:id]].destroy; bump(:fixtures, fixture, {})
    end
    def self.kickoff(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Only a scheduled fixture can start.' unless fixture[:status] == 'scheduled'
      stage = Catalog.find(:stages, fixture[:stage_id])
      raise MK::Conflict, 'Start the stage to lock rosters first.' unless stage[:status] == 'started'
      raise MK::Conflict, 'Resolve scheduling conflicts first.' unless conflicts(fixture).empty?
      teams = DB[:lineup_entries].where(fixture_id: fixture[:id]).select_map(:membership_id).map { |id| Catalog.find(:memberships, id)[:team_id] }
      raise MK::Conflict, 'Select at least one eligible player for each team.' unless [fixture[:home_team_id], fixture[:away_team_id]].all? { |id| teams.include?(id) }
      audit(fixture[:competition_id], 'Kickoff — lineups locked', fixture[:id]); bump(:fixtures, fixture, status: 'started')
    end
    def self.scores(input, fixture)
      home, away = input[:home_score], input[:away_score]
      raise MK::BadRequest, 'Enter integer scores from 0 to 99.' unless home.is_a?(Integer) && away.is_a?(Integer) && (0..99).cover?(home) && (0..99).cover?(away)
      winner = input[:winner_team_id]
      if Catalog.find(:stages, fixture[:stage_id])[:kind] == 'knockout' && home == away
        raise MK::BadRequest, 'Select the winner of the penalty shootout for a drawn knockout match.' unless [fixture[:home_team_id], fixture[:away_team_id]].include?(winner)
      else
        winner = home > away ? fixture[:home_team_id] : home < away ? fixture[:away_team_id] : nil
      end
      { home_score: home, away_score: away, winner_team_id: winner }
    end
    def self.submit_result(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Kick off the fixture before submitting its first result.' unless fixture[:status] == 'started'
      raise MK::Conflict, 'A result already exists; use the correction workflow.' if Standings.latest(fixture[:id])
      values = scores(input, fixture)
      result = ResultSubmission.create(values.merge(competition_id: fixture[:competition_id], fixture_id: fixture[:id], submitted_by: text!(input, :submitted_by))).values
      bump(:fixtures, fixture, status: 'completed'); audit(fixture[:competition_id], 'Result submitted for confirmation', fixture[:id]); result
    end
    def self.confirm_result(input)
      result = record(:result_submissions, input); active!(result[:competition_id])
      raise MK::Conflict, 'Only the latest pending or disputed result can be confirmed.' unless ['pending', 'disputed'].include?(result[:status]) && Standings.latest(result[:fixture_id])[:id] == result[:id]
      raise MK::Conflict, 'Voided match history cannot be confirmed.' if Catalog.find(:fixtures, result[:fixture_id])[:status] == 'void'
      decide(result, input)
    end
    def self.decide(result, input)
      ResultDecision.create(competition_id: result[:competition_id], result_submission_id: result[:id], reviewer: text!(input, :reviewer), reason: text!(input, :reason))
      DB[:disputes].where(result_submission_id: result[:id], status: 'open').update(status: 'resolved', version: Sequel[:version] + 1)
      result = bump(:result_submissions, result, status: 'confirmed')
      audit(result[:competition_id], 'Confirmed result; standings recomputed', result[:fixture_id]); result
    end
    def self.downstream_started?(fixture)
      stage = Catalog.find(:stages, fixture[:stage_id])
      knockout = DB[:stages][competition_id: fixture[:competition_id], kind: 'knockout']
      return false unless knockout
      ds = DB[:fixtures].where(stage_id: knockout[:id], status: ['started', 'completed'])
      ds = ds.where { round > fixture[:round] } if stage[:kind] == 'knockout'
      ds.any?
    end
    def self.invalidate_bracket(fixture)
      knockout = DB[:stages][competition_id: fixture[:competition_id], kind: 'knockout']
      return unless knockout
      stage = Catalog.find(:stages, fixture[:stage_id])
      ds = DB[:bracket_slots].where(stage_id: knockout[:id])
      ds = ds.where { round > fixture[:round] } if stage[:kind] == 'knockout'
      ids = ds.select_map(:fixture_id).compact
      DB[:fixtures].where(id: ids).update(status: 'void', version: Sequel[:version] + 1)
      ds.delete
      bump(:stages, knockout, status: 'draft') if stage[:kind] == 'league'
    end
    def self.dispute(input)
      result = record(:result_submissions, input); active!(result[:competition_id])
      raise MK::Conflict, 'Only the current pending or confirmed result can be disputed.' unless ['pending', 'confirmed'].include?(result[:status]) && Standings.latest(result[:fixture_id])[:id] == result[:id]
      fixture = Catalog.find(:fixtures, result[:fixture_id])
      raise MK::Conflict, 'Voided match history cannot be disputed.' if fixture[:status] == 'void'
      raise MK::Conflict, 'A downstream match has started. Submit a correction for explicit competition review.' if downstream_started?(fixture)
      dispute = Dispute.create(competition_id: result[:competition_id], result_submission_id: result[:id], reason: text!(input, :reason)).values
      bump(:result_submissions, result, status: 'disputed'); invalidate_bracket(fixture)
      audit(result[:competition_id], 'Score disputed; dependent bracket progression blocked', fixture[:id]); dispute
    end
    def self.correct_result(input)
      fixture = record(:fixtures, input); active!(fixture[:competition_id])
      raise MK::Conflict, 'Submit the first result before requesting a correction.' unless fixture[:status] == 'completed' && Standings.latest(fixture[:id])
      values = scores(input, fixture); reason = text!(input, :reason); text!(input, :reviewer)
      if downstream_started?(fixture)
        comp = Catalog.find(:competitions, fixture[:competition_id]); bump(:competitions, comp, status: 'review')
        review = CompetitionReview.create(values.merge(competition_id: fixture[:competition_id], fixture_id: fixture[:id], reason: reason)).values
        audit(fixture[:competition_id], 'Correction held for competition review; downstream games retained', fixture[:id]); return review
      end
      replace_result(fixture, values, input)
    end
    def self.replace_result(fixture, values, input)
      invalidate_bracket(fixture)
      DB[:result_submissions].where(fixture_id: fixture[:id]).exclude(status: 'superseded').each do |result|
        DB[:disputes].where(result_submission_id: result[:id]).update(status: 'resolved')
        bump(:result_submissions, result, status: 'superseded')
      end
      result = ResultSubmission.create(values.merge(competition_id: fixture[:competition_id], fixture_id: fixture[:id], submitted_by: text!(input, :reviewer))).values
      bump(:fixtures, fixture, {}); decide(result, input)
    end
    def self.approve_review(input)
      review = record(:competition_reviews, input)
      raise MK::Conflict, 'This review has already been resolved.' unless review[:status] == 'pending'
      text!(input, :reason); text!(input, :reviewer)
      fixture = Catalog.find(:fixtures, review[:fixture_id])
      replace_result(fixture, review.slice(:home_score, :away_score, :winner_team_id), input)
      comp = Catalog.find(:competitions, review[:competition_id]); bump(:competitions, comp, status: 'active')
      audit(comp[:id], 'Review approved: dependent games voided with history preserved; regenerate bracket', review[:id])
      bump(:competition_reviews, review, status: 'approved')
    end
    def self.reject_review(input)
      review = record(:competition_reviews, input)
      raise MK::Conflict, 'This review has already been resolved.' unless review[:status] == 'pending'
      reason = text!(input, :reason); reviewer = text!(input, :reviewer)
      comp = Catalog.find(:competitions, review[:competition_id]); bump(:competitions, comp, status: 'active')
      audit(comp[:id], "Review rejected by #{reviewer}: #{reason}", review[:id]); bump(:competition_reviews, review, status: 'rejected')
    end
    def self.tie_break(input)
      comp = record(:competitions, input); active!(comp[:id])
      raise MK::Conflict, 'Resolve ties before creating the knockout bracket.' if DB[:bracket_slots].where(competition_id: comp[:id]).any?
      ids = text!(input, :team_order).split(',').map { |v| Integer(v.strip, exception: false) }
      teams = DB[:teams].where(competition_id: comp[:id]).select_map(:id)
      raise MK::BadRequest, 'Provide every team ID exactly once in the decided order.' unless ids.sort_by(&:to_i) == teams.sort
      audit(comp[:id], "Tie decision by #{text!(input, :reviewer)}: #{text!(input, :reason)}. Order: #{ids.join(', ')}")
      bump(:competitions, comp, tie_order: JSON.generate(ids))
    end
    def self.advance(input)
      comp = record(:competitions, input); active!(comp[:id])
      league = DB[:stages][competition_id: comp[:id], kind: 'league']; knockout = DB[:stages][competition_id: comp[:id], kind: 'knockout']
      raise MK::Conflict, 'Add both league and knockout stages.' unless league && knockout
      fixtures = DB[:fixtures].where(stage_id: league[:id]).exclude(status: 'void').all
      raise MK::Conflict, 'Confirm every league result and resolve all disputes before advancing.' if fixtures.empty? || fixtures.any? { |f| !Standings.confirmed(f[:id]) }
      start = time(input[:starts_at]); venue = Catalog.scoped(:venues, input[:venue_id], comp[:id])
      slots = DB[:bracket_slots].where(stage_id: knockout[:id]).order(:round, :position).all
      if slots.empty?
        rows = Standings.rows(comp[:id]); tie_order = JSON.parse(comp[:tie_order])
        raise MK::Conflict, 'A ranking tie needs a recorded manual decision before seeding.' if rows.any? { |row| row[:tied] } && tie_order.sort != rows.map { |row| row[:id] }.sort
        raise MK::Conflict, 'At least four teams are needed for semifinals.' if rows.length < 4
        [[rows[0][:id], rows[3][:id]], [rows[1][:id], rows[2][:id]]].each_with_index do |pair, index|
          make_slot(comp[:id], knockout[:id], 1, index + 1, pair, venue[:id], start + index * 7200)
        end
        bump(:stages, knockout, status: 'published')
      elsif slots.length == 2
        sources = slots.map { |s| s[:fixture_id] }; winners = sources.map { |id| Standings.winner(id) }
        raise MK::Conflict, 'Confirm both semifinal results and resolve disputes first.' if winners.any?(&:nil?)
        make_slot(comp[:id], knockout[:id], 2, 1, winners, venue[:id], start, sources)
      else
        raise MK::Conflict, 'The final already exists. Advancement cannot be repeated.'
      end
      audit(comp[:id], 'Advanced confirmed qualifiers into the knockout bracket'); bump(:competitions, comp, {})
    end
    def self.make_slot(comp_id, stage_id, round, position, pair, venue_id, start, sources = [])
      fixture = Fixture.create(competition_id: comp_id, stage_id: stage_id, home_team_id: pair[0], away_team_id: pair[1], venue_id: venue_id,
                               round: round, starts_at: start, ends_at: start + 5400, status: 'scheduled').values
      issues = conflicts(fixture)
      raise MK::Conflict, issues.join(' · ') unless issues.empty?
      BracketSlot.create(competition_id: comp_id, stage_id: stage_id, round: round, position: position, fixture_id: fixture[:id], home_source_id: sources[0], away_source_id: sources[1])
    end
  end
end
