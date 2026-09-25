# frozen_string_literal: true

module SampleApp32
  class PhotosCreateController < MK::Controller
    route do |r|
      UploadStore.create(r)
    end
  end
end
