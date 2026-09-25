# frozen_string_literal: true

require 'base64'
require 'securerandom'

module SampleApp18
  # Decodes and stores PNG, JPEG and WebP uploads in the local database.
  module UploadStore
    def self.save(input, user)
      content_type, bytes = decode(input)
      image_id = SecureRandom.hex(16)
      DB[:uploads].insert(user_id: user[:id], id: image_id, content_type: content_type, data: Sequel.blob(bytes))
      { image_url: "/uploads/#{image_id}" }
    end

    def self.decode(input)
      value = input.permit(data: String).fetch(:data) { raise MK::BadRequest, 'Select an image' }
      match = %r{\Adata:(image/(?:png|jpeg|webp));base64,([A-Za-z0-9+/=\r\n]+)\z}.match(value)
      raise MK::BadRequest, 'Upload a PNG, JPEG or WebP image' unless match

      bytes = decode_bytes(match[2])
      validate_bytes!(match[1], bytes)
      [match[1], bytes]
    end

    def self.decode_bytes(encoded)
      Base64.strict_decode64(encoded)
    rescue ArgumentError
      raise MK::BadRequest, 'Invalid image encoding'
    end

    def self.validate_bytes!(content_type, bytes)
      raise MK::BadRequest, 'Image must be between 12 bytes and 5 MB' unless (12..5_000_000).cover?(bytes.bytesize)
      raise MK::BadRequest, 'Image bytes do not match the file type' unless valid_signature?(content_type, bytes)
    end

    def self.valid_signature?(content_type, bytes)
      case content_type
      when 'image/png' then bytes.start_with?("\x89PNG\r\n\x1a\n".b) && bytes[12, 4] == 'IHDR'
      when 'image/jpeg' then bytes.start_with?("\xff\xd8\xff".b) && bytes.end_with?("\xff\xd9".b)
      when 'image/webp' then bytes.start_with?('RIFF') && bytes[8, 4] == 'WEBP'
      end
    end
  end
end
