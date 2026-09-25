# frozen_string_literal: true

module SampleApp32
  class PhotosShowController < MK::Controller
    route do |r|
      Catalog.show(r, :photos)
    end
  end
end
