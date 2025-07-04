class AuctionFileProcessor
  attr_reader :errors, :stats

  def initialize(file_path)
    @file_path = file_path
    @errors = []
    @stats = {
      total_lines: 0,
      valid_listings: 0,
      valid_bids: 0,
      invalid_entries: 0,
      auctions_created: 0,
      users_created: 0,
      items_created: 0
    }
    @auctions = {}
    @users = {}
    @items = {}
  end

  def process
    Rails.logger.info "Starting to process file: #{@file_path}"
    
    # First pass: collect all data
    entries = []
    File.foreach(@file_path) do |line|
      @stats[:total_lines] += 1
      next if line.strip.empty?
      
      entry = parse_line(line.strip)
      entries << entry if entry
    end
    
    # Sort entries by timestamp to process chronologically
    entries.sort_by! { |e| e[:timestamp] }
    
    # Second pass: process entries in chronological order
    ActiveRecord::Base.transaction do
      entries.each do |entry|
        if entry[:action] == 'SELL'
          process_listing(entry)
        elsif entry[:action] == 'BUY'
          process_bid(entry)
        end
      end
      
      # Determine winners for all auctions
      @auctions.values.each do |auction|
        auction.determine_winner
      end
    end
    
    Rails.logger.info "Processing complete. Stats: #{@stats}"
    true
  rescue => e
    Rails.logger.error "Error processing file: #{e.message}"
    @errors << "Processing error: #{e.message}"
    false
  end

  def results
    Auction.includes(:item, :seller, :winner, :bids).all
  end

  private

  def parse_line(line)
    parts = line.split('|')
    
    # Basic validation
    return log_invalid_entry(line, "Invalid format") if parts.length < 4
    
    timestamp_str, user_id_str, item_id_str, action = parts[0..3]
    
    # Validate timestamp
    begin
      timestamp = Integer(timestamp_str)
    rescue
      return log_invalid_entry(line, "Invalid timestamp")
    end
    
    # Validate user_id and item_id
    begin
      user_id = Integer(user_id_str)
      item_id = Integer(item_id_str)
    rescue
      return log_invalid_entry(line, "Invalid user_id or item_id")
    end
    
    # Validate action
    unless ['BUY', 'SELL'].include?(action)
      return log_invalid_entry(line, "Invalid action: #{action}")
    end
    
    entry = {
      timestamp: timestamp,
      user_id: user_id,
      item_id: item_id,
      action: action,
      line: line
    }
    
    if action == 'SELL'
      # Parse listing details
      return log_invalid_entry(line, "Missing item name") if parts.length < 5
      
      item_name = parts[4]
      reserve_price = nil
      
      if parts.length >= 6
        begin
          reserve_price = Float(parts[5])
          return log_invalid_entry(line, "Negative reserve price") if reserve_price < 0
        rescue
          return log_invalid_entry(line, "Invalid reserve price")
        end
      end
      
      entry[:item_name] = item_name
      entry[:reserve_price] = reserve_price
    elsif action == 'BUY'
      # Parse bid details
      return log_invalid_entry(line, "Missing bid amount") if parts.length < 5
      
      begin
        amount = Float(parts[4])
        return log_invalid_entry(line, "Negative or zero bid amount") if amount <= 0
      rescue
        return log_invalid_entry(line, "Invalid bid amount")
      end
      
      entry[:amount] = amount
    end
    
    entry
  end

  def log_invalid_entry(line, reason)
    @stats[:invalid_entries] += 1
    @errors << "Invalid entry: #{reason} - Line: #{line}"
    nil
  end

  def process_listing(entry)
    # Find or create user
    user = find_or_create_user(entry[:user_id])
    
    # Create item
    item = @items[entry[:item_id]]
    if item
      @errors << "Duplicate item listing: #{entry[:item_id]}"
      return
    end
    
    item = Item.create!(
      item_id: entry[:item_id],
      name: entry[:item_name],
      user_id: entry[:user_id]
    )
    @items[entry[:item_id]] = item
    @stats[:items_created] += 1
    
    # Create auction
    auction = Auction.create!(
      item: item,
      seller: user,
      reserve_price: entry[:reserve_price],
      started_at: Time.at(entry[:timestamp])
    )
    @auctions[entry[:item_id]] = auction
    @stats[:auctions_created] += 1
    @stats[:valid_listings] += 1
  end

  def process_bid(entry)
    # Find user
    user = find_or_create_user(entry[:user_id])
    
    # Find auction
    auction = @auctions[entry[:item_id]]
    unless auction
      @errors << "Bid on non-existent item: #{entry[:item_id]}"
      return
    end
    
    # Check if user already has a higher bid
    existing_bid = auction.bids.by_user(user).order(amount: :desc).first
    if existing_bid && existing_bid.amount >= entry[:amount]
      @errors << "User #{entry[:user_id]} already has a higher bid on item #{entry[:item_id]}"
      return
    end
    
    # Get current highest bid
    previous_highest = auction.highest_valid_bid
    
    # Create bid
    bid = auction.bids.build(
      bidder: user,
      amount: entry[:amount],
      bid_at: Time.at(entry[:timestamp])
    )
    
    # Validate bid according to business rules
    bid.validate_bid(auction, previous_highest)
    bid.save!
    
    if bid.is_valid
      @stats[:valid_bids] += 1
    else
      @errors << "Invalid bid: User #{entry[:user_id]}, Item #{entry[:item_id]}, Amount #{entry[:amount]}"
    end
  end

  def find_or_create_user(user_id)
    return @users[user_id] if @users[user_id]
    
    user = User.find_by(user_id: user_id)
    unless user
      user = User.create!(user_id: user_id)
      @stats[:users_created] += 1
    end
    
    @users[user_id] = user
    user
  end
end