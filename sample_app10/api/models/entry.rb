# frozen_string_literal: true

require 'uri'
module SampleApp10
  # Sequel model and validation rules for entry records.
  class Entry < Sequel::Model(DB[:entries])
    plugin :defaults_setter
    plugin :validation_helpers
    plugin :timestamps, update_on_create: true
    def validate
      super
      validates_presence [:title, :slug, :body, :kind, :status]
      validates_max_length 160, :title
      validates_max_length 160, :slug
      validates_max_length 600, :summary
      validates_max_length 100_000, :body
      validates_max_length 80, :series
      validates_includes %w[article project], :kind
      validates_includes %w[draft published], :status
      errors.add(:slug, 'must contain lowercase words separated by hyphens') unless /\A[a-z0-9]+(?:-[a-z0-9]+)*\z/.match?(slug.to_s)
      validate_urls
      validate_cover
    end

    def validate_urls
      [:source_url, :demo_url].each do |field|
        next if self[field].to_s.empty?

        uri = parsed_url(self[field])
        errors.add(field, 'must be an HTTP or HTTPS URL') unless uri && %w[http https].include?(uri.scheme) && uri.host && !uri.userinfo
      end
    end

    def parsed_url(value)
      URI.parse(value)
    rescue StandardError
      nil
    end

    def validate_cover
      errors.add(:cover, 'must be a local image') unless cover.to_s.empty? || %r{\A(?:[a-z0-9-]+|/uploads/[a-f0-9]{32})\z}.match?(cover)
    end
  end
end
