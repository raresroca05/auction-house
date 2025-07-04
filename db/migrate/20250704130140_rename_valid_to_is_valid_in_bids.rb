class RenameValidToIsValidInBids < ActiveRecord::Migration[7.2]
  def change
    rename_column :bids, :valid, :is_valid
  end
end
