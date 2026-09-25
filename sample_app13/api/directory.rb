# frozen_string_literal: true

require 'json'
module SampleApp13
  # Queries places and manages contributor submissions.
  module Directory
    CATEGORIES = %w[cafes study-spaces repair-shops makerspaces landmarks].freeze
    AMENITIES = ['Wi-Fi', 'Power outlets', 'Quiet space', 'Step-free entry', 'Outdoor seating', 'Tools available'].freeze
    FIELDS = { name: String, description: String, category: String, latitude: [Float, Integer], longitude: [Float, Integer], opening_notes: String, accessibility: String,
               photos: Array, amenities: Array }.freeze
    def self.text!(value, min, max, label)
      raise MK::ValidationError, "#{label} must contain #{min}–#{max} characters" unless value.is_a?(String) && (min..max).cover?(value.strip.length)

      value.strip
    end
  end
end

require_relative 'directory/queries'
require_relative 'directory/map_bounds'
require_relative 'directory/validation'
require_relative 'directory/submissions'
require_relative 'directory/reviews'
