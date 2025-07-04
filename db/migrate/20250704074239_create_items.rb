class CreateItems < ActiveRecord::Migration[7.2]
  def change
    create_table :items do |t|
      t.integer :item_id
      t.string :name
      t.integer :user_id

      t.timestamps
    end
    add_index :items, :item_id, unique: true
    add_index :items, :user_id
  end
end
