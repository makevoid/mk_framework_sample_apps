# frozen_string_literal: true

require 'net/http'
require 'json'
require 'uri'
module SampleApp19
  # Fetches and normalizes astronomy metadata for the local archive.
  module NASA
    class Unavailable < StandardError; end
    @mutex = Mutex.new
    @last_attempt = Time.at(0)
    def self.fetch(start_date, end_date)
      @mutex.synchronize do
        raise Unavailable, 'Please wait a moment before another NASA request.' if Time.now - @last_attempt < 10

        @last_attempt = Time.now
        fetch_rows(start_date, end_date)
      end
    rescue Unavailable
      raise
    rescue StandardError
      # Never include transport exceptions or URLs: query strings contain the server key.
      raise Unavailable, 'NASA could not be reached. Your local archive and journal are available.'
    end

    def self.fetch_rows(start_date, end_date)
      response = fetch_response(start_date, end_date)
      rows = JSON.parse(response.body)
      rows = [rows] if rows.is_a?(Hash)
      raise Unavailable, 'NASA returned an unexpected response.' unless rows.is_a?(Array) && rows.length <= 7

      rows.map { |row| normalize(row, start_date, end_date) }
    end

    def self.fetch_response(start_date, end_date)
      uri = URI('https://api.nasa.gov/planetary/apod')
      uri.query = URI.encode_www_form(api_key: ENV.fetch('NASA_API_KEY', 'DEMO_KEY'), start_date: start_date.to_s, end_date: end_date.to_s, thumbs: true)
      response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 5, read_timeout: 12) { |http| http.get(uri.request_uri) }
      raise Unavailable, 'NASA is unavailable or its request limit was reached. Your saved archive is still available.' unless response.is_a?(Net::HTTPSuccess)
      raise Unavailable, 'NASA returned an oversized response.' if response.body.bytesize > 2_000_000

      response
    end

    def self.safe_url(value, optional: false)
      return '' if optional && value.to_s.empty?

      uri = URI.parse(value.to_s)
      raise Unavailable, 'NASA returned an unsupported media URL.' unless %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo

      uri.scheme = 'https'
      uri.to_s
    end

    def self.normalize(row, first, last)
      day = Date.iso8601(row.fetch('date'))
      raise Unavailable, 'NASA returned an unexpected date.' unless (first..last).cover?(day)
      raise Unavailable, 'NASA returned an unsupported media type.' unless %w[image video].include?(row['media_type'])

      copyright = row.fetch('copyright', 'NASA / APOD — see original page for image credits').to_s[0, 2000]
      { date: day, title: row.fetch('title').to_s[0, 500], explanation: row.fetch('explanation').to_s[0, 30_000], media_type: row['media_type'], url: safe_url(row['url']),
        thumbnail_url: safe_url(row['thumbnail_url'], optional: true), copyright: copyright, fetched_at: Time.now.utc }
    end
  end
end
