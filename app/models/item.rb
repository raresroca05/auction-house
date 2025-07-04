class Item < ApplicationRecord
  belongs_to :user, foreign_key: 'user_id', primary_key: 'user_id'
  has_one :auction
  
  validates :item_id, presence: true, uniqueness: true
  validates :name, presence: true
  validates :user_id, presence: true
end
