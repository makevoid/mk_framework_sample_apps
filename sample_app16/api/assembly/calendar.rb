# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp16
  # Calendar operations for assembly.
  module Assembly
    def self.calendar(key)
      w = DB[:workshops][id: key] or raise MK::NotFound
      parent = public_event(w[:event_id])
      escape = ->(s) { s.to_s.gsub('\\', '\\\\').gsub(/\r?\n/, '\\n').gsub(',', '\\,').gsub(';', '\\;') }
      lines = ['BEGIN:VCALENDAR', 'VERSION:2.0', 'PRODID:-//Assembly//Local events//EN', 'CALSCALE:GREGORIAN', 'BEGIN:VEVENT', "UID:assembly-#{key}@local.test",
               "DTSTAMP:#{Time.now.utc.strftime('%Y%m%dT%H%M%SZ')}", "DTSTART:#{w[:starts_at].utc.strftime('%Y%m%dT%H%M%SZ')}",
               "DTEND:#{w[:ends_at].utc.strftime('%Y%m%dT%H%M%SZ')}", "SUMMARY:#{escape.call(w[:title])}", "LOCATION:#{escape.call(parent[:venue])}",
               "DESCRIPTION:#{escape.call(w[:agenda])}", 'END:VEVENT', 'END:VCALENDAR']
      "#{lines.flat_map { |line| fold_calendar_line(line) }.join("\r\n")}\r\n"
    end

    def self.fold_calendar_line(line)
      # Fold at 75 UTF-8 octets without splitting a codepoint.
      chunks = ['']
      line.each_char do |character|
        chunks << ' ' if chunks.last.bytesize + character.bytesize > 75
        chunks[-1] += character
      end
      chunks
    end
  end
end
