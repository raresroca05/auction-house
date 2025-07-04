class CreateAuctions < ActiveRecord::Migration[7.2]
  def change
    create_table :auctions do |t|
      t.references :item, null: false, foreign_key: true
      t.references :seller, null: false, foreign_key: { to_table: :users }
      t.decimal :reserve_price, precision: 10, scale: 2
      t.decimal :winning_bid_amount, precision: 10, scale: 2
      t.references :winner, null: true, foreign_key: { to_table: :users }
      t.datetime :started_at

      t.timestamps
    end
  end
end
