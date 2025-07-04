class Auction < ApplicationRecord
  belongs_to :item
  belongs_to :seller, class_name: 'User'
  belongs_to :winner, class_name: 'User', optional: true
  has_many :bids, dependent: :destroy
  
  validates :started_at, presence: true
  
  def highest_valid_bid
    bids.where(is_valid: true).order(amount: :desc).first
  end
  
  def determine_winner
    winning_bid = highest_valid_bid
    if winning_bid && (!reserve_price || winning_bid.amount >= reserve_price)
      update(winner: winning_bid.bidder, winning_bid_amount: winning_bid.amount)
    end
  end
end
