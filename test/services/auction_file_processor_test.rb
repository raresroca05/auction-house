require 'test_helper'

class AuctionFileProcessorTest < ActiveSupport::TestCase
  def setup
    @temp_file = Rails.root.join('tmp', 'test_auction_file.txt')
  end
  
  def teardown
    File.delete(@temp_file) if File.exist?(@temp_file)
    Bid.destroy_all
    Auction.destroy_all
    Item.destroy_all
    User.destroy_all
  end
  
  test "processes valid auction file successfully" do
    write_test_file([
      "1627304213|1|1|SELL|toaster",
      "1627304248|2|2|SELL|macbook_pro|1000.00",
      "1627304250|3|1|BUY|15.00",
      "1627304316|4|2|BUY|1100.00"
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    assert processor.process
    
    assert_equal 2, Auction.count
    assert_equal 2, Item.count
    assert_equal 4, User.count
    assert_equal 2, Bid.count
  end
  
  test "respects bid increment rule of 5%" do
    write_test_file([
      "1627304213|1|1|SELL|item",
      "1627304250|2|1|BUY|100.00",
      "1627304260|3|1|BUY|104.00", # Invalid - less than 5% increase
      "1627304270|4|1|BUY|105.00"  # Valid - exactly 5% increase
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    processor.process
    
    auction = Auction.first
    valid_bids = auction.bids.where(valid: true)
    
    assert_equal 2, valid_bids.count
    assert_equal 105.00, auction.highest_valid_bid.amount
  end
  
  test "respects reserve price" do
    write_test_file([
      "1627304213|1|1|SELL|item|100.00",
      "1627304250|2|1|BUY|50.00",  # Below reserve
      "1627304260|3|1|BUY|150.00"  # Above reserve
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    processor.process
    
    auction = Auction.first
    auction.determine_winner
    
    assert_equal 3, auction.winner.user_id
    assert_equal 150.00, auction.winning_bid_amount
  end
  
  test "discards bids before listing" do
    write_test_file([
      "1627304250|2|1|BUY|50.00",  # Bid before listing
      "1627304213|1|1|SELL|item",
      "1627304260|3|1|BUY|60.00"   # Valid bid
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    processor.process
    
    auction = Auction.first
    valid_bids = auction.bids.where(valid: true)
    
    assert_equal 1, valid_bids.count
    assert_equal 60.00, valid_bids.first.amount
  end
  
  test "handles invalid entries gracefully" do
    write_test_file([
      "invalid_timestamp|1|1|SELL|item",
      "1627304213|invalid_user|1|SELL|item",
      "1627304213|1|1|INVALID_ACTION|item",
      "1627304213|1|1|SELL", # Missing item name
      "1627304213|1|1|BUY", # Missing bid amount
      "1627304213|1|1|SELL|valid_item"
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    assert processor.process
    
    assert_equal 1, Auction.count
    assert_equal 5, processor.errors.count
  end
  
  test "only keeps highest bid per user per item" do
    write_test_file([
      "1627304213|1|1|SELL|item",
      "1627304250|2|1|BUY|100.00",
      "1627304260|2|1|BUY|80.00",  # Lower bid from same user - should be ignored
      "1627304270|2|1|BUY|120.00"  # Higher bid from same user - should be kept
    ])
    
    processor = AuctionFileProcessor.new(@temp_file)
    processor.process
    
    auction = Auction.first
    user_bids = auction.bids.joins(:bidder).where(users: { user_id: 2 })
    
    assert_equal 2, user_bids.count
    assert_equal 120.00, user_bids.order(amount: :desc).first.amount
  end
  
  private
  
  def write_test_file(lines)
    File.open(@temp_file, 'w') do |file|
      lines.each { |line| file.puts(line) }
    end
  end
end