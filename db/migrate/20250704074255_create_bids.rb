class CreateBids < ActiveRecord::Migration[7.2]
  def change
    create_table :bids do |t|
      t.references :auction, null: false, foreign_key: true
      t.references :bidder, null: false, foreign_key: { to_table: :users }
      t.decimal :amount, precision: 10, scale: 2, null: false
      t.datetime :bid_at, null: false
      t.boolean :valid, default: false

      t.timestamps
    end
  end
end
