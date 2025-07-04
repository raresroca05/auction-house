require "test_helper"

class BidTest < ActiveSupport::TestCase
  def setup
    @user1 = User.create!(user_id: 1)
    @user2 = User.create!(user_id: 2)
    @seller = User.create!(user_id: 3)
    @item = Item.create!(item_id: 1, name: "test_item", user_id: 3)
    @auction = Auction.create!(
      item: @item,
      seller: @seller,
      started_at: Time.now - 1.hour,
      reserve_price: 100.00
    )
  end
  
  test "validates bid after auction start time" do
    bid = @auction.bids.build(
      bidder: @user1,
      amount: 150.00,
      bid_at: @auction.started_at - 10.minutes
    )
    
    bid.validate_bid(@auction, nil)
    assert_equal false, bid.valid
  end
  
  test "validates bid meets 5% increment rule" do
    first_bid = @auction.bids.create!(
      bidder: @user1,
      amount: 100.00,
      bid_at: @auction.started_at + 10.minutes,
      valid: true
    )
    
    # Invalid bid - only 4% increase
    second_bid = @auction.bids.build(
      bidder: @user2,
      amount: 104.00,
      bid_at: @auction.started_at + 20.minutes
    )
    
    second_bid.validate_bid(@auction, first_bid)
    assert_equal false, second_bid.valid
    
    # Valid bid - 5% increase
    third_bid = @auction.bids.build(
      bidder: @user2,
      amount: 105.00,
      bid_at: @auction.started_at + 30.minutes
    )
    
    third_bid.validate_bid(@auction, first_bid)
    assert_equal true, third_bid.valid
  end
  
  test "first bid must meet reserve price" do
    # Invalid first bid - below reserve
    bid = @auction.bids.build(
      bidder: @user1,
      amount: 50.00,
      bid_at: @auction.started_at + 10.minutes
    )
    
    bid.validate_bid(@auction, nil)
    assert_equal false, bid.valid
    
    # Valid first bid - meets reserve
    bid2 = @auction.bids.build(
      bidder: @user1,
      amount: 100.00,
      bid_at: @auction.started_at + 10.minutes
    )
    
    bid2.validate_bid(@auction, nil)
    assert_equal true, bid2.valid
  end
end