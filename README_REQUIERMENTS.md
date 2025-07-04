# Mast technical test

At Mast, we make extensive use of Ruby and Rails. This exercise is designed to
test your knowledge of and fluency with these, as well as your general
problem-solving ability.

**You are welcome to use AI tools (ChatGPT, Claude, GitHub Copilot, etc.) to help
with this exercise. We're interested in seeing how you work with these tools to
solve complex problems efficiently.**

## The problem

We're running an auction house. Our legacy system generates large text files
containing all the auctions and bids in the system.

You need to create a Rails app that can handle large auction files and display
the results. The system must be able to process files with tens of thousands
of entries efficiently.

```cucumber
Given I am a user of the site
And I have navigated to the root page
When I upload an auctions file
Then I should see a list of auctions, each with:
 - the name of the item
 - the ID of the item
 - the user ID of the seller
 - the user ID of the winner
 - the amount of the winning bid
 - the reserve price (if any)
```

## The bids file

The file containing the list of bids and listings is formatted as follows.

Each line is a series of fields, separated by the pipe character (`|`). The
list of fields is as follows:

* date as UNIX epoch (integer)
* user ID of bidder or seller (integer)
* ID of item (integer) - either the item being bid on if the row is a bid, or
  of the item being listed if the row is a listing
* action - either 'BUY' or 'SELL' depending on whether the row is a bid or a listing
* if the row is a bid (i.e. action is 'BUY'), the price of the bid
* if the row is an auction listing (i.e. action is 'SELL'), the format is: `name|reserve_price` (reserve price is optional)

Example item listing without reserve:
```
1627305213|11111111|2222222|SELL|toaster
```

Example item listing with reserve price:
```
1627305213|11111111|2222222|SELL|toaster|50.00
```

Example bid:
```
1627305548|33333|2222222|BUY|25.10
```

## The task

Create a Rails app that processes auction files and displays the results. Your solution should handle both small and large files efficiently.

### Requirements

* Process auction data files and determine winners
* Provide a way for users to upload files and view results
* Handle files with 50,000+ entries in a reasonable time (under 30 seconds)
* Include both web interface and API endpoints

### Business Rules

* Invalid bids (e.g. on items that do not exist) should be discarded
* Bids made before a listing began should be discarded
* Bids below reserve price should be discarded
* **Bidding Increments**: Each bid must be at least 5% higher than the previous highest bid
* If a user makes multiple bids on the same item, only the highest valid bid counts
* The rows in the file are not necessarily in chronological order

### What to deliver

1. Complete Rails application
2. Instructions for setup and running
3. Brief explanation of your approach and architecture decisions
4. Any tests you think are important

## Time Expectation

This exercise should take approximately **3 hours** to complete. Focus on delivering a working solution that demonstrates your approach to the key challenges rather than a fully polished application.

## Evaluation Criteria

We'll be evaluating your solution based on:

* **Problem-solving approach**: How you tackled the performance and complexity challenges
* **Code quality**: Readable, maintainable code with appropriate error handling
* **Architecture decisions**: Your technical choices and trade-offs
* **Performance**: How efficiently your solution handles large files
* **User experience**: Both web interface and API design
* **Testing**: Coverage of important functionality
* **Documentation**: Clear explanation of your approach and decisions
* **AI Tool Usage**: How effectively you leveraged AI tools to solve complex problems

## Submitting your solution

Please zip up your complete solution and send it by email to henry@usemast.com. 

Include any documentation you think is helpful for understanding and running your solution.

Do not commit it publicly to GitHub, GitLab or any code hosting site.
