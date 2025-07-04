class AuctionsController < ApplicationController
  def index
    @auctions = Auction.includes(:item, :seller, :winner).all
    @stats = {
      total_auctions: @auctions.count,
      auctions_with_winners: @auctions.where.not(winner_id: nil).count,
      total_revenue: @auctions.sum(:winning_bid_amount) || 0
    }
  end

  def upload
    # Display upload form
  end

  def process_file
    if params[:file].blank?
      redirect_to upload_auctions_path, alert: "Please select a file to upload"
      return
    end
    
    # Clear existing data
    Bid.destroy_all
    Auction.destroy_all
    Item.destroy_all
    User.destroy_all
    
    # Save uploaded file temporarily
    uploaded_file = params[:file]
    temp_file = Rails.root.join('tmp', uploaded_file.original_filename)
    
    File.open(temp_file, 'wb') do |file|
      file.write(uploaded_file.read)
    end
    
    # Process the file - use optimized processor for large files
    file_size = File.size(temp_file)
    processor = if file_size > 1_000_000 # 1MB
                  OptimizedAuctionFileProcessor.new(temp_file)
                else
                  AuctionFileProcessor.new(temp_file)
                end
    
    if processor.process
      flash[:notice] = "File processed successfully! #{processor.stats[:auctions_created]} auctions created."
      redirect_to auctions_path
    else
      # Limit error messages to prevent cookie overflow
      error_summary = if processor.errors.count > 5
                        "#{processor.errors.first(5).join(', ')}... and #{processor.errors.count - 5} more errors"
                      else
                        processor.errors.join(', ')
                      end
      flash[:alert] = "Error processing file: #{error_summary}"
      redirect_to upload_auctions_path
    end
  ensure
    # Clean up temp file
    File.delete(temp_file) if temp_file && File.exist?(temp_file)
  end
end