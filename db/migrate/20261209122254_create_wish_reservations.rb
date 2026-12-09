class CreateWishReservations < ActiveRecord::Migration[8.1]
  def change
    create_table :wish_reservations do |t|
      t.references :event, null: false, foreign_key: true
      t.references :wish, null: false, foreign_key: true
      t.references :user, null: false, foreign_key: true

      t.timestamps
    end

    add_index :wish_reservations, [:event_id, :wish_id], unique: true
  end
end