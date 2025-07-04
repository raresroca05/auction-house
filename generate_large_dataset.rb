#!/usr/bin/env ruby

require 'time'

# Configuration
NUM_ENTRIES = 50_000
NUM_USERS = 1_000
NUM_ITEMS = 5_000
INVALID_ENTRY_RATE = 0.05 # 5% invalid entries

# Item names for variety
ITEM_NAMES = [
  'laptop', 'smartphone', 'tablet', 'headphones', 'camera', 'watch', 'bicycle',
  'guitar', 'piano', 'violin', 'painting', 'sculpture', 'book', 'chair', 'table',
  'sofa', 'bed', 'refrigerator', 'microwave', 'toaster', 'blender', 'vacuum',
  'car', 'motorcycle', 'boat', 'tv', 'monitor', 'keyboard', 'mouse', 'printer',
  'scanner', 'projector', 'speaker', 'amplifier', 'turntable', 'vinyl_record',
  'jewelry', 'necklace', 'ring', 'bracelet', 'earrings', 'sunglasses', 'bag',
  'wallet', 'shoes', 'jacket', 'dress', 'shirt', 'pants', 'hat', 'scarf'
]

# Generate time range (last 30 days)
end_time = Time.now.to_i
start_time = end_time - (30 * 24 * 60 * 60)

def random_timestamp(start_time, end_time)
  rand(start_time..end_time)
end

def random_price(min = 5.0, max = 2000.0)
  (rand * (max - min) + min).round(2)
end

def generate_invalid_entry(type, start_time, end_time)
  case type
  when :malformed_pipe
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}INVALID#{rand(1..NUM_ITEMS)}|BUY|#{random_price}"
  when :missing_field
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}"
  when :invalid_action
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}|INVALID|#{random_price}"
  when :negative_price
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}|BUY|-#{random_price}"
  when :non_numeric_price
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}|BUY|not_a_number"
  when :invalid_timestamp
    "not_a_timestamp|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}|BUY|#{random_price}"
  when :empty_line
    ""
  when :extra_pipes
    "#{random_timestamp(start_time, end_time)}|#{rand(1..NUM_USERS)}|#{rand(1..NUM_ITEMS)}|BUY|#{random_price}|extra|data"
  end
end

puts "Generating #{NUM_ENTRIES} auction entries..."

entries = []
item_listings = {}

# First, generate some listings to ensure we have items to bid on
(NUM_ITEMS / 10).times do |i|
  item_id = rand(1..NUM_ITEMS)
  next if item_listings[item_id] # Skip if already created

  timestamp = random_timestamp(start_time, end_time)
  user_id = rand(1..NUM_USERS)
  item_name = ITEM_NAMES.sample

  # 30% chance of having a reserve price
  if rand < 0.3
    reserve_price = random_price(10.0, 500.0)
    entry = "#{timestamp}|#{user_id}|#{item_id}|SELL|#{item_name}|#{reserve_price}"
  else
    entry = "#{timestamp}|#{user_id}|#{item_id}|SELL|#{item_name}"
  end

  entries << entry
  item_listings[item_id] = timestamp
end

# Generate remaining entries (mix of bids and listings)
remaining_entries = NUM_ENTRIES - entries.length

remaining_entries.times do |i|
  if rand < INVALID_ENTRY_RATE
    # Generate invalid entry
    invalid_types = [:malformed_pipe, :missing_field, :invalid_action, :negative_price,
                     :non_numeric_price, :invalid_timestamp, :empty_line, :extra_pipes]
    entries << generate_invalid_entry(invalid_types.sample, start_time, end_time)
  elsif rand < 0.2 # 20% chance of listing (after accounting for invalid entries)
    # Generate listing
    item_id = rand(1..NUM_ITEMS)
    timestamp = random_timestamp(start_time, end_time)
    user_id = rand(1..NUM_USERS)
    item_name = ITEM_NAMES.sample

    # 30% chance of having a reserve price
    if rand < 0.3
      reserve_price = random_price(10.0, 500.0)
      entry = "#{timestamp}|#{user_id}|#{item_id}|SELL|#{item_name}|#{reserve_price}"
    else
      entry = "#{timestamp}|#{user_id}|#{item_id}|SELL|#{item_name}"
    end

    entries << entry
    item_listings[item_id] = timestamp
  else
    # Generate bid
    item_id = rand(1..NUM_ITEMS)
    timestamp = random_timestamp(start_time, end_time)
    user_id = rand(1..NUM_USERS)
    price = random_price(1.0, 1500.0)

    entries << "#{timestamp}|#{user_id}|#{item_id}|BUY|#{price}"
  end

  if (i + 1) % 10000 == 0
    puts "Generated #{i + 1} entries..."
  end
end

# Shuffle entries to make them non-chronological
entries.shuffle!

# Write to file
filename = "large-auction-input.txt"
File.open(filename, 'w') do |file|
  entries.each { |entry| file.puts entry }
end

puts "Generated #{filename} with #{entries.length} entries"
puts "Estimated invalid entries: #{(NUM_ENTRIES * INVALID_ENTRY_RATE).to_i}"
puts "Unique items with listings: #{item_listings.keys.length}"
puts "File size: #{File.size(filename) / 1024.0 / 1024.0}MB"
