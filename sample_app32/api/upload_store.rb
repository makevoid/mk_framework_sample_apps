# frozen_string_literal: true

require 'base64'
module SampleApp32
  module UploadStore
    def self.create(request)
      input = request.input.permit(encounter_id: Integer, caption: String, data: String)
      Catalog.bounded(input.slice(:caption))
      content_type, bytes = decode(input[:data])
      Catalog.transaction do
        encounter = Catalog.find(:encounters, input[:encounter_id])
        photo = Photo.create(encounter_id: encounter[:id], caption: input[:caption], source_type: 'upload', content_type: content_type, data: Sequel.blob(bytes)).values
        Catalog.touch(Catalog.project_id(:encounters, encounter))
        photo.reject { |key, _value| key == :data }
      end
    end

    def self.decode(value)
      match = %r{\Adata:(image/(?:png|jpeg|webp));base64,([A-Za-z0-9+/=]+)\z}.match(value.to_s)
      raise MK::BadRequest, 'Choose a PNG, JPEG or WebP image data URL.' unless match

      bytes = Base64.strict_decode64(match[2])
      raise MK::BadRequest, 'Image must be between 12 bytes and 5 MB.' unless (12..5_000_000).cover?(bytes.bytesize)
      raise MK::BadRequest, 'Image bytes do not match the declared file type.' unless valid_signature?(match[1], bytes)

      [match[1], bytes]
    rescue ArgumentError
      raise MK::BadRequest, 'Invalid image encoding.'
    end

    def self.valid_signature?(content_type, bytes)
      case content_type
      when 'image/png' then bytes.start_with?("\x89PNG\r\n\x1a\n".b) && bytes[12, 4] == 'IHDR'
      when 'image/jpeg' then bytes.start_with?("\xff\xd8\xff".b) && bytes.end_with?("\xff\xd9".b)
      when 'image/webp' then bytes.start_with?('RIFF') && bytes[8, 4] == 'WEBP'
      end
    end

    def self.file(id)
      photo = Catalog.find(:photos, id)
      raise MK::NotFound, 'This is a generated demo illustration; its local asset is supplied by the frontend.' unless photo[:source_type] == 'upload'

      photo
    end
  end
end
