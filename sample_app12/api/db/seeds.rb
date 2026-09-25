# frozen_string_literal: true

require_relative '../app'
module SampleApp12
  # Inserts this sample’s illustrative data through the explicit seed task.
  module Seeds
    LISTINGS = [
      ['iPhone 14 Pro · 256 GB', 'phones', 'Apple', 48_500, 'Like new', 'Zurich', 'Kreis 4', 'phone', { 'storage' => '256 GB', 'battery_health' => '92' }],
      ['MacBook Pro 14 · M2 Pro', 'laptops', 'Apple', 119_000, 'Good', 'Zurich', 'Wiedikon', 'laptop', { 'cpu' => 'M2 Pro', 'ram' => '16 GB', 'storage' => '512 GB' }],
      ['Small build. Serious performance.', 'pc-builds', 'Custom', 84_000, 'Like new', 'Winterthur', 'Altstadt', 'pc',
       { 'cpu' => 'Ryzen 7 7700', 'gpu' => 'RTX 4060', 'ram' => '32 GB', 'storage' => '1 TB SSD' }],
      ['Steam Deck · ready for the weekend', 'consoles', 'Valve', 28_500, 'Good', 'Baden', 'Town centre', 'console', { 'storage' => '512 GB' }],
      ['iPad Air · a fresh creative start', 'tablets', 'Apple', 34_000, 'Good', 'Zug', 'Old town', 'phone', { 'storage' => '256 GB', 'battery_health' => '94' }],
      ['ThinkPad X1 · dependable daily driver', 'laptops', 'Lenovo', 62_000, 'Fair', 'Uster', 'Station quarter', 'laptop',
       { 'cpu' => 'Intel i7', 'ram' => '16 GB', 'storage' => '1 TB SSD' }],
      ['Quiet workstation · compact PC', 'pc-builds', 'Custom', 97_000, 'Like new', 'Zurich', 'Seefeld', 'pc',
       { 'cpu' => 'Ryzen 9 7900', 'gpu' => 'RTX 4070', 'ram' => '64 GB', 'storage' => '2 TB SSD' }],
      ['Handheld console · 1 TB edition', 'consoles', 'Valve', 39_500, 'Like new', 'Winterthur', 'Töss', 'console', { 'storage' => '1 TB' }]
    ].freeze

    def self.run
      DB.transaction do
        seed_users
        seed_listings
      end
    end

    def self.seed_users
      [['Mara Keller', 'seller@reboot.test', 'seller122334', 'member'], ['Alex Meyer', 'buyer@reboot.test', 'buyer122334', 'member'],
       ['Market admin', 'admin@reboot.test', 'admin122334', 'admin']].each do |name, email, password, role|
        DB[:users].insert(name: name, email: email, password_hash: Auth.hash_password(password), role: role, created_at: Time.now.utc) unless DB[:users][email: email]
      end
    end

    def self.seed_listings
      owner = DB[:users][email: 'seller@reboot.test'][:id]
      rows = LISTINGS
      rows.each_with_index { |record, i| seed_listing(record, i, owner) }
    end

    def self.seed_listing(record, index, owner)
      title, category, brand, price, condition, town, area, photo, specs = record
      return if Listing[title: title]

      item = Listing.create(title: title, description: 'Carefully looked after and ready for its next owner. Everything works as expected. You are welcome to test it ' \
                              'when we meet. Original charger included. Fictional demo listing with illustrative artwork.', category: category, brand: brand,
                            price_cents: price, condition: condition, town: town, neighborhood: area, pickup: 'Flexible', status: index == 7 ? 'reserved' : 'published',
                            owner_id: owner, specs_json: JSON.generate(specs), review_note: '')
      DB[:photos].insert(listing_id: item.id, url: photo, position: 0)
    end
  end
end
