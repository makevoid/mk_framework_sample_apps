# frozen_string_literal: true

module SampleApp32
  class PhotosIndexController < MK::Controller
    route do |r|
      Catalog.index(r, :photos)
    end
  end
end
