# RecognitionDAO

A decentralized autonomous organization (DAO) smart contract built on the Stacks blockchain for transparent learner achievement recognition and subsidy distribution. The contract enables peer-based evaluation with reputation-weighted voting mechanisms to fairly assess and reward student accomplishments.

## Overview

RecognitionDAO provides a transparent, community-driven platform for:
- Recognizing and validating learner achievements
- Distributing subsidies based on peer evaluation
- Building reputation scores through participation
- Creating accountability in educational funding

The contract implements a democratic voting system where votes are weighted by each participant's reputation score, ensuring that experienced community members have proportionally more influence while maintaining transparency.

## Features

### Core Functionality
- **Learner Registration**: Students can self-register to participate in the ecosystem
- **Achievement Submission**: Learners submit achievements with requested subsidy amounts
- **Reputation-Weighted Voting**: Community members vote on achievements with votes weighted by reputation
- **Automated Finalization**: Achievements are approved or rejected based on 60% approval threshold
- **Subsidy Distribution**: Approved achievements receive STX token subsidies from the pool
- **Reputation Management**: Dynamic reputation scores that increase with approved achievements

### Key Features
- **Transparent Voting**: All votes and outcomes are recorded on-chain
- **Time-Bound Voting**: Each achievement has a 24-hour voting period (144 blocks)
- **Minimum Reputation Requirements**: Configurable threshold to prevent vote spam
- **Subsidy Pool Management**: Community-funded pool with transparent tracking
- **Vote Weight Calculation**: Reputation score directly determines vote weight
- **Achievement Status Tracking**: Clear lifecycle from active to distributed

## Technical Specifications

### Blockchain Information
- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 3
- **Epoch**: Latest

### Contract Constants
```clarity
contract-owner: tx-sender (deployer address)
err-owner-only: u100
err-not-found: u101
err-already-exists: u102
err-invalid-amount: u103
err-insufficient-funds: u104
err-already-voted: u105
err-voting-closed: u106
err-invalid-reputation: u107
err-unauthorized: u108
```

### Data Structures

#### Learner Reputation Map
```clarity
{
  reputation-score: uint,        // Current reputation score
  achievements-count: uint,      // Number of approved achievements
  total-votes-cast: uint,        // Total votes participated in
  member-since: uint            // Block height of registration
}
```

#### Achievement Map
```clarity
{
  learner: principal,              // Achievement submitter
  title: (string-ascii 100),       // Achievement title
  description: (string-utf8 500),  // Detailed description
  subsidy-amount: uint,            // Requested subsidy in micro-STX
  votes-for: uint,                 // Number of approving votes
  votes-against: uint,             // Number of rejecting votes
  total-weighted-votes: uint,      // Sum of reputation-weighted votes
  status: (string-ascii 20),       // "active", "approved", "rejected", "distributed"
  created-at: uint,                // Block height of creation
  voting-ends-at: uint             // Block height when voting closes
}
```

#### Achievement Vote Map
```clarity
{
  vote: bool,         // true = for, false = against
  weight: uint,       // Reputation weight of vote
  voted-at: uint      // Block height of vote
}
```

### System Parameters
- **Initial Reputation Score**: 10 (assigned to new learners)
- **Minimum Reputation to Vote**: 10 (configurable by owner)
- **Voting Period**: 144 blocks (~24 hours)
- **Approval Threshold**: 60% of votes must be in favor
- **Reputation Increase per Approved Achievement**: 5 points

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contract
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests and scripts

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd RecognitionDAO
```

2. Install Clarinet (if not already installed):
```bash
# macOS/Linux
curl -L https://github.com/hirosystems/clarinet/releases/download/latest/clarinet-linux-x64.tar.gz | tar xz
sudo mv clarinet /usr/local/bin/

# Or use Homebrew on macOS
brew install clarinet
```

3. Verify installation:
```bash
clarinet --version
```

4. Check the contract:
```bash
cd RecognitionDAO_contract
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### 1. Register as a Learner

```clarity
(contract-call? .RecognitionDAO register-learner)
```

**Response**: `(ok true)`

**Initial State**: New learner receives reputation score of 10

### 2. Submit an Achievement

```clarity
(contract-call? .RecognitionDAO submit-achievement
  "Completed Advanced Blockchain Course"
  u"Successfully completed a 12-week advanced blockchain development course covering smart contracts, DeFi protocols, and security best practices."
  u1000000) ;; 1 STX in micro-STX
```

**Response**: `(ok true)`

**Achievement ID**: Automatically incremented from achievement counter

### 3. Vote on an Achievement

```clarity
(contract-call? .RecognitionDAO vote-on-achievement
  u1        ;; achievement-id
  true)     ;; vote-for (true = approve, false = reject)
```

**Response**: `(ok true)`

**Requirements**:
- Voter must be registered
- Voter must have minimum reputation (default: 10)
- Voting period must be active
- Voter cannot vote twice on same achievement

### 4. Finalize Achievement Voting

```clarity
(contract-call? .RecognitionDAO finalize-achievement u1)
```

**Response**: `(ok "approved")` or `(ok "rejected")`

**Conditions**:
- Voting period must have ended (144 blocks passed)
- Achievement status must be "active"
- Requires 60% approval rate

### 5. Distribute Subsidy

```clarity
(contract-call? .RecognitionDAO distribute-subsidy u1)
```

**Response**: `(ok true)`

**Requirements**:
- Achievement must be approved
- Subsidy pool must have sufficient funds
- Transfers STX to learner and updates status to "distributed"

### 6. Fund the Subsidy Pool

```clarity
(contract-call? .RecognitionDAO fund-subsidy-pool u10000000) ;; 10 STX
```

**Response**: `(ok true)`

**Note**: Anyone can contribute to the subsidy pool

### 7. Query Functions

#### Get Learner Reputation
```clarity
(contract-call? .RecognitionDAO get-learner-reputation 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Achievement Details
```clarity
(contract-call? .RecognitionDAO get-achievement u1)
```

#### Get Vote Details
```clarity
(contract-call? .RecognitionDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

#### Get Subsidy Pool Balance
```clarity
(contract-call? .RecognitionDAO get-subsidy-pool)
```

#### Check if Voting is Active
```clarity
(contract-call? .RecognitionDAO is-voting-active u1)
```

## Contract Functions Documentation

### Public Functions

#### `register-learner`
Registers a new learner in the system.

**Parameters**: None

**Returns**: `(response bool uint)`

**Initial Values**:
- reputation-score: 10
- achievements-count: 0
- total-votes-cast: 0
- member-since: current block height

**Errors**:
- `err-already-exists (u102)`: Learner already registered

---

#### `submit-achievement`
Submits a new achievement proposal for community voting.

**Parameters**:
- `title (string-ascii 100)`: Achievement title
- `description (string-utf8 500)`: Detailed description
- `subsidy-amount (uint)`: Requested subsidy in micro-STX

**Returns**: `(response bool uint)`

**Effects**:
- Creates new achievement with "active" status
- Sets voting period to 144 blocks (~24 hours)
- Increments achievement counter

**Errors**:
- `err-not-found (u101)`: Submitter not registered
- `err-invalid-amount (u103)`: Subsidy amount is zero

---

#### `vote-on-achievement`
Cast a reputation-weighted vote on an achievement.

**Parameters**:
- `achievement-id (uint)`: ID of achievement to vote on
- `vote-for (bool)`: true for approval, false for rejection

**Returns**: `(response bool uint)`

**Effects**:
- Records vote with reputation weight
- Updates achievement vote counts
- Increments voter's total-votes-cast

**Errors**:
- `err-not-found (u101)`: Achievement or voter not found
- `err-invalid-reputation (u107)`: Insufficient reputation to vote
- `err-voting-closed (u106)`: Voting period ended or status not "active"
- `err-already-voted (u105)`: Voter already voted on this achievement

---

#### `finalize-achievement`
Finalizes voting and determines achievement outcome.

**Parameters**:
- `achievement-id (uint)`: Achievement to finalize

**Returns**: `(response (string-ascii 20) uint)`

**Effects** (if approved):
- Sets status to "approved"
- Increases learner reputation by 5
- Increments learner's achievements-count

**Effects** (if rejected):
- Sets status to "rejected"

**Errors**:
- `err-not-found (u101)`: Achievement not found
- `err-voting-closed (u106)`: Voting still active or already finalized

**Logic**: Requires 60% or more votes in favor for approval

---

#### `distribute-subsidy`
Distributes subsidy for an approved achievement.

**Parameters**:
- `achievement-id (uint)`: Approved achievement ID

**Returns**: `(response bool uint)`

**Effects**:
- Transfers STX from contract to learner
- Decreases subsidy pool
- Increases total subsidies distributed
- Sets achievement status to "distributed"

**Errors**:
- `err-not-found (u101)`: Achievement not found
- `err-unauthorized (u108)`: Achievement not approved
- `err-insufficient-funds (u104)`: Subsidy pool lacks funds

---

#### `fund-subsidy-pool`
Adds funds to the subsidy pool.

**Parameters**:
- `amount (uint)`: Amount in micro-STX to contribute

**Returns**: `(response bool uint)`

**Effects**:
- Transfers STX from sender to contract
- Increases subsidy pool balance

**Errors**:
- `err-invalid-amount (u103)`: Amount is zero

**Note**: Anyone can fund the pool

---

#### `set-min-reputation`
Updates minimum reputation required to vote (owner only).

**Parameters**:
- `new-min (uint)`: New minimum reputation threshold

**Returns**: `(response bool uint)`

**Effects**:
- Updates min-reputation-to-vote variable

**Errors**:
- `err-owner-only (u100)`: Caller is not contract owner

---

### Read-Only Functions

#### `get-learner-reputation`
Retrieves reputation data for a learner.

**Parameters**:
- `learner (principal)`: Learner's principal address

**Returns**: `(optional {...})`

---

#### `get-achievement`
Retrieves achievement details.

**Parameters**:
- `achievement-id (uint)`: Achievement ID

**Returns**: `(optional {...})`

---

#### `get-vote`
Retrieves vote details for a specific voter on an achievement.

**Parameters**:
- `achievement-id (uint)`: Achievement ID
- `voter (principal)`: Voter's principal address

**Returns**: `(optional {...})`

---

#### `get-subsidy-pool`
Returns current subsidy pool balance.

**Returns**: `(response uint uint)`

---

#### `get-total-distributed`
Returns total subsidies distributed to date.

**Returns**: `(response uint uint)`

---

#### `get-achievement-counter`
Returns current achievement counter value.

**Returns**: `(response uint uint)`

---

#### `get-min-reputation-to-vote`
Returns minimum reputation required to vote.

**Returns**: `(response uint uint)`

---

#### `is-voting-active`
Checks if voting is still active for an achievement.

**Parameters**:
- `achievement-id (uint)`: Achievement ID

**Returns**: `(response bool uint)`

**Logic**: Returns true if status is "active" and current block height <= voting-ends-at

## Deployment Guide

### Local Deployment (Devnet)

1. Start Clarinet console:
```bash
cd RecognitionDAO_contract
clarinet console
```

2. Deploy the contract:
```clarity
::deploy_contract RecognitionDAO contracts/RecognitionDAO.clar
```

3. Interact with the contract in the console:
```clarity
(contract-call? .RecognitionDAO register-learner)
```

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`

2. Ensure you have testnet STX tokens (get from [faucet](https://explorer.stacks.co/sandbox/faucet))

3. Deploy using Clarinet:
```bash
clarinet deploy --testnet
```

4. Note the contract address for interaction

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Audit the contract thoroughly before deployment

4. Deploy using Clarinet:
```bash
clarinet deploy --mainnet
```

5. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. **Fund the Subsidy Pool**: Transfer initial STX to enable distributions
```clarity
(contract-call? .RecognitionDAO fund-subsidy-pool u100000000) ;; 100 STX
```

2. **Configure Parameters** (optional): Adjust minimum reputation if needed
```clarity
(contract-call? .RecognitionDAO set-min-reputation u15)
```

3. **Register Initial Learners**: Onboard first community members

4. **Monitor Contract**: Track achievements, votes, and distributions

## Security Notes

### Access Control
- **Owner Functions**: Only `set-min-reputation` is restricted to contract owner
- **Public Participation**: All core functions are permissionless after registration
- **One-Time Actions**: Registration and voting per achievement are one-time only

### Voting Security
- **Double-Voting Prevention**: Each principal can only vote once per achievement
- **Reputation Gating**: Minimum reputation requirement prevents Sybil attacks
- **Time Bounds**: Fixed 24-hour voting periods prevent manipulation
- **Weighted Votes**: Higher reputation = more influence, earned through approved achievements

### Economic Security
- **Subsidy Pool Isolation**: Funds held in contract, released only for approved achievements
- **Balance Checks**: Distributions require sufficient pool balance
- **Transparent Tracking**: All subsidies and distributions recorded on-chain
- **No Withdrawal**: Once funded, pool can only be distributed to approved achievements

### Known Limitations
1. **No Vote Retraction**: Votes cannot be changed once cast
2. **Fixed Voting Period**: 144 blocks cannot be modified per achievement
3. **No Delegation**: Votes must be cast directly, no proxy voting
4. **Reputation Only Increases**: No mechanism to decrease reputation for bad actors
5. **No Achievement Editing**: Submitted achievements cannot be modified
6. **Simple Approval Logic**: 60% threshold is hardcoded, not configurable

### Best Practices

#### For Learners
- Provide detailed, accurate achievement descriptions
- Request reasonable subsidy amounts based on effort
- Participate in voting to build reputation
- Wait for voting period to complete before expecting results

#### For Voters
- Review achievement details carefully before voting
- Vote honestly based on merit
- Participate regularly to maintain community standards
- Build reputation through consistent participation

#### For Contract Owner
- Set reasonable minimum reputation thresholds
- Monitor subsidy pool levels
- Ensure pool is adequately funded
- Consider community feedback for parameter adjustments

#### For Funders
- Contribute to subsidy pool to support learners
- Monitor distribution patterns
- Verify achievements align with educational goals

### Audit Recommendations
- Conduct thorough security audit before mainnet deployment
- Test all edge cases in devnet/testnet environments
- Verify arithmetic operations cannot overflow
- Review access controls and permission boundaries
- Test contract behavior with multiple concurrent users
- Validate token transfer logic and pool accounting

### Emergency Considerations
- No emergency stop mechanism exists
- No funds recovery mechanism for contract owner
- No ability to reverse distributed subsidies
- Consider adding emergency functions in future versions

## Contributing

Contributions are welcome! Please consider:
- Adding comprehensive test coverage
- Improving documentation
- Suggesting feature enhancements
- Reporting bugs or security issues

## License

Please refer to the project license file for terms and conditions.

## Support

For questions, issues, or discussions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language resources
- Consult Stacks blockchain documentation

## Resources

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Reference](https://docs.stacks.co/clarity/)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)
- [Stacks Explorer](https://explorer.stacks.co/)
- [Hiro Platform](https://www.hiro.so/)
