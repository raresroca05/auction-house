class User < ApplicationRecord
  has_many :items, foreign_key: 'user_id', primary_key: 'user_id'
  has_many :auctions_as_seller, class_name: 'Auction', foreign_key: 'seller_id'
  has_many :auctions_as_winner, class_name: 'Auction', foreign_key: 'winner_id'
  has_many :bids, foreign_key: 'bidder_id'
  
  validates :user_id, presence: true, uniqueness: true
end
