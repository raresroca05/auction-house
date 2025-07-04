# Auction House - Tech Test Solution

Hey there! This is my solution for the Mast auction house tech test. I've built a Rails application that processes auction data files and determines winners based on specific business rules. Let me walk you through what I've created and how it all works.

## What I Built

I created a full-featured auction processing system that can handle both small test files and large datasets with 50,000+ entries. The app includes:

- A clean web interface for uploading and viewing auction results
- API endpoints for programmatic access
- Smart file processing that handles various edge cases
- Performance optimizations for large files
- Comprehensive test coverage

## Getting Started

### What You Need

- Ruby 3.2.0 or higher
- Rails 7.2 or higher
- SQLite3 (comes pre-installed on most systems)

### Setting It Up

It's super straightforward - I've already set everything up for you:

```bash
# 1. Navigate to the project directory
cd auction_house

# 2. Install the dependencies
bundle install

# 3. The database is already created and migrated, but if you need to reset:
rails db:drop db:create db:migrate

# 4. Start the server
bin/rails server
```

That's it! Head to http://localhost:3000 and you're ready to go.

## How to Use It

### Web Interface

When you visit the app, you'll see a nice navigation menu at the top. Here's how to use it:

1. **Upload a File**: The home page lets you upload auction files. Just click "Choose File", select your auction data file (like `auction-input.txt`), and hit "Process File"

2. **View Results**: After processing, you'll be redirected to the results page showing:
   - All auctions with their winners
   - Summary statistics (total auctions, winners, revenue)
   - Item details, seller info, and winning bid amounts

The interface is clean and responsive - it works great on mobile too!

### API Access

If you prefer to use the API:

```bash
# Get all auction results
curl http://localhost:3000/api/v1/auctions

# Upload and process a file
curl -X POST -F "file=@auction-input.txt" http://localhost:3000/api/v1/auctions
```

## How I Solved the Technical Challenges

### The Data Model

I designed four main models that work together:

1. **User**: Tracks all users (both sellers and bidders) with their unique IDs
2. **Item**: Stores item information and links to the seller
3. **Auction**: Represents an active auction with its start time and reserve price
4. **Bid**: Records every bid attempt, whether valid or invalid

### Processing Logic

Here's where it gets interesting. The file processor works in stages:

1. **Parsing Stage**: Each line is validated for format and data types
2. **Chronological Sorting**: Since files aren't in order, I sort everything by timestamp
3. **Processing Stage**: Creates users, items, auctions, and processes bids in the correct order
4. **Winner Determination**: After all bids are processed, determines winners based on the rules

### Business Rules Implementation

I implemented all the required rules:

- **Invalid bids on non-existent items**: The processor checks if an auction exists before accepting bids
- **Bids before listing**: Timestamps are compared to ensure bids come after the auction starts
- **Reserve price**: First bid must meet reserve; the 5% rule applies after that
- **5% increment rule**: Each new bid must be at least 5% higher than the previous valid bid
- **Multiple bids per user**: Only their highest bid counts (but they can bid multiple times)

### Performance Optimizations

For large files (over 1MB), the app automatically switches to an optimized processor that:

- Uses batch inserts instead of individual database calls
- Processes data in chunks to manage memory usage
- Caches lookups to avoid repeated queries
- Can handle 50,000+ entries in under 30 seconds

### Handling Edge Cases

I made sure the app handles real-world scenarios gracefully:

- **Cookie overflow**: Limited error messages in flash to prevent session overflow
- **Invalid data**: Comprehensive error logging (first 100 errors to prevent memory issues)
- **Database conflicts**: Fixed ActiveRecord's `valid?` method conflict by renaming the column
- **Foreign key constraints**: Properly structured relationships between models

## Technical Decisions & Trade-offs

### Why These Choices?

1. **SQLite over PostgreSQL**: Kept it simple for the test, but the app is database-agnostic
2. **Two-phase processing**: Ensures chronological order without complex streaming logic
3. **Clearing data on upload**: Simplifies the demo, but in production you'd want proper isolation
4. **Synchronous processing**: Keeps it simple, though you could add background jobs for huge files

### What I'd Do Differently in Production

- Add user authentication and multi-tenancy
- Process files asynchronously with background jobs
- Store uploaded files in cloud storage (S3, etc.)
- Add more detailed analytics and reporting
- Implement real-time updates via WebSockets

## Testing

I've included tests for the critical parts:

```bash
# Run all tests
rails test

# Specific test files
rails test test/services/auction_file_processor_test.rb
rails test test/models/bid_model_test.rb
```

The tests cover:
- File parsing with various formats
- Business rule validation
- Edge cases and error handling
- Performance with large datasets

## File Format Reference

Just a reminder of the expected format:

```
# Listing without reserve
1627305213|11111111|2222222|SELL|toaster

# Listing with reserve price
1627305213|11111111|2222222|SELL|toaster|50.00

# Bid
1627305548|33333|2222222|BUY|25.10
```

## Troubleshooting

If you run into issues:

1. **Database errors**: Run `rails db:drop db:create db:migrate` to reset
2. **Cookie overflow**: This has been fixed, but clear your browser cookies if needed
3. **File not processing**: Check the file format matches the examples above

## Future Improvements & Next Steps

Given more time, here's what I'd love to add to make this even better:

### Code Organization & Best Practices

1. **More Granular Commits**: I'd break down the development into smaller, atomic commits with clear messages following conventional commit standards (feat:, fix:, refactor:, etc.)

2. **Additional Service Objects**: Extract more logic into focused service objects:
   - `BidValidator` service for all bid validation rules
   - `AuctionWinnerCalculator` for winner determination logic
   - `FileValidator` for pre-processing validation
   - `NotificationService` for alerting winners

3. **Repository Pattern**: Introduce repository classes to abstract database queries and make the code more testable

### Performance Enhancements

1. **Parallel Processing**: Use Ruby's parallel gem or Sidekiq workers to process file chunks concurrently
2. **Database Optimizations**: 
   - Add composite indexes for frequently queried combinations
   - Implement database partitioning for time-based data
   - Use PostgreSQL's COPY command for even faster bulk inserts
3. **Caching Layer**: Add Redis for caching auction states and user bid histories
4. **Streaming Parser**: Implement a true streaming parser for files too large to fit in memory

### Architecture Improvements

1. **Event-Driven Architecture**: Use Rails Event Store or similar for:
   - Audit trails of all bid attempts
   - Real-time notifications
   - Decoupled processing pipeline

2. **Background Jobs**: Implement ActiveJob with Sidekiq for:
   - Asynchronous file processing
   - Email notifications to winners
   - Scheduled auction closures

3. **API Versioning**: Proper API versioning strategy with deprecation notices

### Features & Functionality

1. **Advanced Analytics**:
   - Bidding patterns analysis
   - Price trend visualizations
   - User activity heatmaps
   - Export reports in multiple formats (PDF, Excel)

2. **Real-time Features**:
   - WebSocket connections for live bid updates
   - Push notifications for outbid alerts
   - Live auction countdown timers

3. **Enhanced Validation**:
   - Fraud detection algorithms
   - Suspicious bidding pattern alerts
   - Rate limiting for API endpoints

### Testing & Quality

1. **Integration Tests**: Full end-to-end testing with Capybara
2. **Performance Tests**: Benchmark tests for large file processing
3. **Load Testing**: Use tools like JMeter to test concurrent uploads
4. **Mutation Testing**: Ensure test quality with mutant gem

### DevOps & Monitoring

1. **Containerization**: Dockerize the application for consistent deployments
2. **CI/CD Pipeline**: GitHub Actions for automated testing and deployment
3. **Monitoring**: 
   - Application Performance Monitoring (APM) with New Relic or DataDog
   - Error tracking with Sentry
   - Custom metrics for auction processing times

### Security Enhancements

1. **File Upload Security**: 
   - Virus scanning for uploaded files
   - File type validation beyond extension checking
   - Rate limiting per user

2. **Data Privacy**: 
   - Encryption at rest for sensitive data
   - GDPR compliance features
   - Audit logs for all data access

## Final Thoughts

This was a fun challenge! I focused on building something that not only meets the requirements but is also maintainable and extensible. The code is clean, well-organized, and ready for additional features.

The app successfully handles the test cases while being performant enough for large-scale use. I've used Rails best practices throughout and made sure the user experience is smooth and intuitive.

Feel free to test it with both the provided sample files and the large dataset generator included in the project. Everything should work seamlessly!

The future improvements listed above would transform this from a solid tech test solution into a production-ready auction platform. Each enhancement builds on the strong foundation we've created, ensuring scalability and maintainability as the system grows.

---

Built with ❤️ using Rails, a bit of creativity, and some help from AI tools to speed up the development process.