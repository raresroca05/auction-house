class OptimizedAuctionFileProcessor
  attr_reader :errors, :stats

  BATCH_SIZE = 1000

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
    @auction_cache = {}
    @user_cache = {}
    @item_cache = {}
    @user_highest_bids = {}
  end

  def process
    Rails.logger.info "Starting optimized processing of file: #{@file_path}"
    start_time = Time.now
    
    # First pass: collect and sort entries
    entries = []
    File.foreach(@file_path).with_index do |line, index|
      @stats[:total_lines] += 1
      next if line.strip.empty?
      
      entry = parse_line(line.strip)
      entries << entry if entry
      
      # Process in batches to avoid memory issues
      if entries.size >= BATCH_SIZE * 10
        entries.sort_by! { |e| e[:timestamp] }
        process_batch(entries.shift(BATCH_SIZE * 5))
      end
    end
    
    # Process remaining entries
    entries.sort_by! { |e| e[:timestamp] }
    process_batch(entries)
    
    # Final pass: determine winners
    ActiveRecord::Base.transaction do
      @auction_cache.values.each do |auction_data|
        auction = Auction.find(auction_data[:id])
        winning_bid = auction.bids.where(is_valid: true).order(amount: :desc).first
        
        if winning_bid && (!auction.reserve_price || winning_bid.amount >= auction.reserve_price)
          auction.update_columns(
            winner_id: winning_bid.bidder_id,
            winning_bid_amount: winning_bid.amount
          )
        end
      end
    end
    
    elapsed_time = Time.now - start_time
    Rails.logger.info "Processing complete in #{elapsed_time.round(2)} seconds. Stats: #{@stats}"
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
    
    return log_invalid_entry(line, "Invalid format") if parts.length < 4
    
    timestamp_str, user_id_str, item_id_str, action = parts[0..3]
    
    begin
      timestamp = Integer(timestamp_str)
      user_id = Integer(user_id_str)
      item_id = Integer(item_id_str)
    rescue
      return log_invalid_entry(line, "Invalid data types")
    end
    
    unless ['BUY', 'SELL'].include?(action)
      return log_invalid_entry(line, "Invalid action: #{action}")
    end
    
    entry = {
      timestamp: timestamp,
      user_id: user_id,
      item_id: item_id,
      action: action
    }
    
    if action == 'SELL'
      return log_invalid_entry(line, "Missing item name") if parts.length < 5
      
      entry[:item_name] = parts[4]
      
      if parts.length >= 6
        begin
          reserve_price = Float(parts[5])
          return log_invalid_entry(line, "Negative reserve price") if reserve_price < 0
          entry[:reserve_price] = reserve_price
        rescue
          return log_invalid_entry(line, "Invalid reserve price")
        end
      end
    elsif action == 'BUY'
      return log_invalid_entry(line, "Missing bid amount") if parts.length < 5
      
      begin
        amount = Float(parts[4])
        return log_invalid_entry(line, "Invalid bid amount") if amount <= 0
        entry[:amount] = amount
      rescue
        return log_invalid_entry(line, "Invalid bid amount")
      end
    end
    
    entry
  end

  def log_invalid_entry(line, reason)
    @stats[:invalid_entries] += 1
    @errors << "Invalid entry: #{reason} - Line: #{line[0..100]}" if @errors.size < 100
    nil
  end

  def process_batch(entries)
    ActiveRecord::Base.transaction do
      # Bulk create users
      user_ids = entries.map { |e| e[:user_id] }.uniq
      existing_users = User.where(user_id: user_ids).pluck(:user_id, :id).to_h
      
      new_users = user_ids - existing_users.keys
      if new_users.any?
        User.insert_all(new_users.map { |uid| { user_id: uid, created_at: Time.now, updated_at: Time.now } })
        @stats[:users_created] += new_users.size
      end
      
      # Refresh user cache
      User.where(user_id: user_ids).each do |user|
        @user_cache[user.user_id] = user.id
      end
      
      # Process entries
      listings_to_create = []
      bids_to_create = []
      
      entries.each do |entry|
        if entry[:action] == 'SELL'
          process_listing_batch(entry, listings_to_create)
        elsif entry[:action] == 'BUY'
          process_bid_batch(entry, bids_to_create)
        end
      end
      
      # Bulk create items and auctions
      if listings_to_create.any?
        items_data = listings_to_create.map do |listing|
          {
            item_id: listing[:item_id],
            name: listing[:item_name],
            user_id: listing[:user_id],
            created_at: Time.now,
            updated_at: Time.now
          }
        end
        
        Item.insert_all(items_data)
        @stats[:items_created] += items_data.size
        
        # Create auctions
        Item.where(item_id: listings_to_create.map { |l| l[:item_id] }).each do |item|
          listing = listings_to_create.find { |l| l[:item_id] == item.item_id }
          auction = Auction.create!(
            item_id: item.id,
            seller_id: @user_cache[listing[:user_id]],
            reserve_price: listing[:reserve_price],
            started_at: Time.at(listing[:timestamp])
          )
          
          @auction_cache[item.item_id] = {
            id: auction.id,
            started_at: auction.started_at,
            reserve_price: auction.reserve_price
          }
          @stats[:auctions_created] += 1
        end
        
        @stats[:valid_listings] += listings_to_create.size
      end
      
      # Bulk create bids
      if bids_to_create.any?
        valid_bids = bids_to_create.map do |bid_data|
          {
            auction_id: bid_data[:auction_id],
            bidder_id: bid_data[:bidder_id],
            amount: bid_data[:amount],
            bid_at: bid_data[:bid_at],
            is_valid: bid_data[:is_valid],
            created_at: Time.now,
            updated_at: Time.now
          }
        end
        
        Bid.insert_all(valid_bids)
        @stats[:valid_bids] += valid_bids.count { |b| b[:is_valid] }
      end
    end
  end

  def process_listing_batch(entry, listings_to_create)
    if @item_cache[entry[:item_id]]
      @errors << "Duplicate item listing: #{entry[:item_id]}" if @errors.size < 100
      return
    end
    
    @item_cache[entry[:item_id]] = true
    listings_to_create << entry
  end

  def process_bid_batch(entry, bids_to_create)
    auction_data = @auction_cache[entry[:item_id]]
    unless auction_data
      @errors << "Bid on non-existent item: #{entry[:item_id]}" if @errors.size < 100
      return
    end
    
    # Check user's highest bid for this item
    user_item_key = "#{entry[:user_id]}_#{entry[:item_id]}"
    if @user_highest_bids[user_item_key] && @user_highest_bids[user_item_key] >= entry[:amount]
      return
    end
    
    bid_time = Time.at(entry[:timestamp])
    valid = true
    
    # Basic validation
    if bid_time < auction_data[:started_at]
      valid = false
    end
    
    # Store user's highest bid
    @user_highest_bids[user_item_key] = entry[:amount]
    
    bids_to_create << {
      auction_id: auction_data[:id],
      bidder_id: @user_cache[entry[:user_id]],
      amount: entry[:amount],
      bid_at: bid_time,
      is_valid: valid
    }
  end
end