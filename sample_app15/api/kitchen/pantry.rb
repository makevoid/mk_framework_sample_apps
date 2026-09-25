# frozen_string_literal: true

# Shared namespace for this sample's API.
module SampleApp15
  # Pantry operations for kitchen.
  module Kitchen
    def self.pantry(request)
      user = Auth.require_user!(request)
      { pantry: DB[:pantry_entries].where(user_id: user[:id]).order(:ingredient_id, :unit).all.map { |x| x.merge(name: DB[:ingredients][id: x[:ingredient_id]][:name]) } }
    end

    def self.stock(request)
      user = Auth.require_user!(request)
      input = request.input.permit(ingredient_id: Integer, quantity: [Float, Integer], unit: String)
      raise MK::ValidationError, 'Select a catalog ingredient and supported unit' unless DB[:ingredients][id: input[:ingredient_id]] && UNITS.key?(input[:unit])

      amount = quantity(input[:quantity])
      row = DB.transaction(mode: :immediate) do
        ds = DB[:pantry_entries].where(user_id: user[:id], ingredient_id: input[:ingredient_id], unit: input[:unit])
        if ds.any? then ds.update(quantity: amount) else DB[:pantry_entries].insert(user_id: user[:id], ingredient_id: input[:ingredient_id], unit: input[:unit],
                                                                                    quantity: amount)
        end
        ds.first
      end
      { pantry_entry: row }
    end

    def self.remove_stock(request)
      user = Auth.require_user!(request)
      ds = DB[:pantry_entries].where(user_id: user[:id], id: id(request))
      row = ds.first or raise MK::NotFound
      ds.delete
      { pantry_entry: row }
    end
  end
end
