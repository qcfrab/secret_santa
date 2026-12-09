class MakeWishReservationsGlobalPerWish < ActiveRecord::Migration[8.1]
  def change
    remove_index :wish_reservations, [:event_id, :wish_id], if_exists: true

    if index_exists?(:wish_reservations, :wish_id)
      remove_index :wish_reservations, :wish_id
    end
    add_index :wish_reservations, :wish_id, unique: true

    if column_exists?(:wish_reservations, :event_id)
      remove_reference :wish_reservations, :event, foreign_key: true
    end
  end
end