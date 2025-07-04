module Api
  module V1
    class AuctionsController < ApplicationController
      skip_before_action :verify_authenticity_token
      
      def index
        auctions = Auction.includes(:item, :seller, :winner)
        
        render json: {
          auctions: auctions.map do |auction|
            {
              id: auction.id,
              item_name: auction.item.name,
              item_id: auction.item.item_id,
              seller_id: auction.seller.user_id,
              winner_id: auction.winner&.user_id,
              winning_bid_amount: auction.winning_bid_amount,
              reserve_price: auction.reserve_price,
              started_at: auction.started_at,
              total_bids: auction.bids.count,
              valid_bids: auction.bids.where(is_valid: true).count
            }
          end,
          stats: {
            total_auctions: auctions.count,
            auctions_with_winners: auctions.where.not(winner_id: nil).count,
            total_revenue: auctions.sum(:winning_bid_amount) || 0
          }
        }
      end
      
      def create
        if params[:file].blank?
          render json: { error: "No file provided" }, status: :bad_request
          return
        end
        
        # Clear existing data
        Bid.destroy_all
        Auction.destroy_all
        Item.destroy_all
        User.destroy_all
        
        # Save uploaded file temporarily
        uploaded_file = params[:file]
        temp_file = Rails.root.join('tmp', "api_upload_#{Time.now.to_i}.txt")
        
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
          render json: {
            success: true,
            stats: processor.stats,
            message: "File processed successfully"
          }
        else
          render json: {
            success: false,
            errors: processor.errors,
            stats: processor.stats
          }, status: :unprocessable_entity
        end
      ensure
        # Clean up temp file
        File.delete(temp_file) if temp_file && File.exist?(temp_file)
      end
    end
  end
end