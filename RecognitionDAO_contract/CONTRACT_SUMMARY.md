# RecognitionDAO Smart Contract

## Overview
A learner achievement voting contract that enables transparent subsidy distribution and student recognition through peer evaluation with reputation-weighted scoring.

## Key Features

### 1. **Learner Registration & Reputation System**
- Learners can register themselves in the system
- Each learner starts with a reputation score of 10
- Reputation increases (+5) when achievements are approved
- Tracks total votes cast and achievements earned

### 2. **Achievement Submission**
- Registered learners can submit achievements with:
  - Title (up to 100 ASCII characters)
  - Description (up to 500 UTF-8 characters)
  - Requested subsidy amount
- Each achievement enters a voting period (~24 hours / 144 blocks)

### 3. **Reputation-Weighted Voting**
- Only learners with sufficient reputation (default: 10+) can vote
- Vote weight equals voter's reputation score
- Each voter can only vote once per achievement
- Tracks votes-for and votes-against counts
- Voting closes after the specified period

### 4. **Achievement Finalization**
- After voting ends, achievements can be finalized
- Requires 60% approval to pass
- Approved achievements increase learner reputation
- Rejected achievements are marked accordingly

### 5. **Subsidy Distribution**
- Approved achievements can receive subsidy payments
- Funds are distributed from the subsidy pool
- Only approved achievements can receive distributions
- Tracks total subsidies distributed

### 6. **Subsidy Pool Management**
- Anyone can fund the subsidy pool
- Contract owner can adjust minimum reputation requirements
- Transparent tracking of pool balance and distributions

## Public Functions

### Learner Management
- `register-learner()` - Register as a new learner
- `get-learner-reputation(principal)` - View learner reputation (read-only)

### Achievement Workflow
- `submit-achievement(title, description, subsidy-amount)` - Submit new achievement
- `vote-on-achievement(achievement-id, vote-for)` - Cast reputation-weighted vote
- `finalize-achievement(achievement-id)` - Finalize voting and determine outcome
- `distribute-subsidy(achievement-id)` - Distribute funds for approved achievements

### Pool Management
- `fund-subsidy-pool(amount)` - Add funds to subsidy pool
- `set-min-reputation(new-min)` - Update minimum voting reputation (owner only)

### Query Functions (Read-Only)
- `get-achievement(achievement-id)` - Get achievement details
- `get-vote(achievement-id, voter)` - Get specific vote details
- `get-subsidy-pool()` - Check pool balance
- `get-total-distributed()` - View total subsidies distributed
- `get-achievement-counter()` - Get total achievements submitted
- `get-min-reputation-to-vote()` - Check minimum reputation required
- `is-voting-active(achievement-id)` - Check if voting is still open

## Error Codes
- `u100` - Owner-only operation
- `u101` - Record not found
- `u102` - Already exists
- `u103` - Invalid amount
- `u104` - Insufficient funds
- `u105` - Already voted
- `u106` - Voting closed
- `u107` - Invalid reputation
- `u108` - Unauthorized operation

## Workflow Example

1. **Setup**: Learners register with `register-learner()`
2. **Funding**: Community funds pool with `fund-subsidy-pool(amount)`
3. **Achievement**: Learner submits achievement with `submit-achievement(...)`
4. **Voting**: Peers vote using `vote-on-achievement(id, true/false)`
5. **Finalization**: After 24h, anyone calls `finalize-achievement(id)`
6. **Distribution**: If approved, `distribute-subsidy(id)` sends funds

## Technical Details

- **Language**: Clarity (Stacks blockchain)
- **Clarity Version**: 3
- **Voting Period**: 144 blocks (~24 hours)
- **Approval Threshold**: 60%
- **Initial Reputation**: 10 points
- **Reputation Gain**: +5 per approved achievement

## Status
✅ Contract compiled successfully with 3 minor warnings (expected for user input handling)
