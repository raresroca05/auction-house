class Bid < ApplicationRecord
  belongs_to :auction
  belongs_to :bidder, class_name: 'User'
  
  validates :amount, presence: true, numericality: { greater_than: 0 }
  validates :bid_at, presence: true
  
  scope :valid_bids, -> { where(is_valid: true) }
  scope :by_user, ->(user) { where(bidder: user) }
  
  def validate_bid(auction, previous_highest_bid)
    self.is_valid = true
    
    # Check if bid is after auction started
    if bid_at < auction.started_at
      self.is_valid = false
      return
    end
    
    # Check if bid meets minimum increment (5% higher than previous)
    if previous_highest_bid && amount < (previous_highest_bid.amount * 1.05)
      self.is_valid = false
      return
    end
    
    # Check against reserve price if this is the first bid
    if !previous_highest_bid && auction.reserve_price && amount < auction.reserve_price
      self.is_valid = false
      return
    end
  end
end
