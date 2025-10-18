# Decentralized Community Infrastructure Governance Contract

## Overview

This smart contract enables transparent, community-driven decision-making for local infrastructure projects through stake-weighted voting and on-chain fund management. Built on the Stacks blockchain using Clarity, it provides a complete governance framework for proposing, voting on, funding, and executing infrastructure projects.

## Features

- **Stake-Based Voting**: Community members register as voters by staking STX tokens
- **Proposal Management**: Create and track infrastructure project proposals with detailed metadata
- **Democratic Voting Process**: Time-bound voting periods with quorum requirements
- **Fund Management**: Secure on-chain funding collection and disbursement
- **Access Control**: Multi-level authorization with contract owner and administrators
- **Recipient Verification**: Whitelist system for approved fund recipients

## Contract Constants

### Status Identifiers
- `status-proposed (u0)`: Initial proposal state
- `status-voting (u1)`: Active voting period
- `status-approved (u2)`: Passed quorum and majority vote
- `status-rejected (u3)`: Failed to pass vote
- `status-executed (u4)`: Funds disbursed to recipient

### Voting Parameters
- **Minimum Voting Period**: 144 blocks (approximately 24 hours)
- **Maximum Voting Period**: 1,008 blocks (approximately 1 week)
- **Quorum Requirement**: 20% of registered voters must participate

### Financial Thresholds
- **Minimum Proposal Amount**: 1,000,000 micro-STX (1 STX)
- **Minimum Voting Stake**: 1,000,000 micro-STX (1 STX)

### String Length Limits
- **Title**: 5-100 characters
- **Description**: 10-500 characters

## Error Codes

### Access Control
- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-INVALID-PRINCIPAL (u112)`: Invalid or zero address provided

### Project Management
- `ERR-PROJECT-NOT-FOUND (u101)`: Proposal ID does not exist
- `ERR-INVALID-PROJECT-STATUS (u102)`: Operation not allowed in current status
- `ERR-PROJECT-ALREADY-EXECUTED (u110)`: Proposal already executed

### Voting Process
- `ERR-VOTING-PERIOD-EXPIRED (u103)`: Voting window has closed
- `ERR-VOTING-PERIOD-ACTIVE (u104)`: Voting still in progress
- `ERR-ALREADY-VOTED (u105)`: Voter has already cast their vote
- `ERR-INVALID-VOTING-PERIOD (u109)`: Duration outside allowed range
- `ERR-QUORUM-NOT-MET (u111)`: Insufficient voter participation
- `ERR-NOT-ELIGIBLE-VOTER (u108)`: Caller not registered or lacks minimum stake

### Financial Operations
- `ERR-INSUFFICIENT-FUNDS (u106)`: Amount below required threshold
- `ERR-INVALID-AMOUNT (u107)`: Invalid numerical value provided

### Data Validation
- `ERR-INVALID-STRING-LENGTH (u113)`: String outside acceptable length range

## Core Functions

### Voter Registration

#### `register-as-voter`
```clarity
(register-as-voter (stake-amount uint))
```
Registers the caller as an eligible voter by staking STX tokens.

**Parameters:**
- `stake-amount`: Amount of micro-STX to stake (minimum 1 STX)

**Returns:** `(ok true)` on success

#### `increase-voter-stake`
```clarity
(increase-voter-stake (additional-stake uint))
```
Allows registered voters to increase their staked amount.

**Parameters:**
- `additional-stake`: Additional micro-STX to add to existing stake

**Returns:** `(ok true)` on success

### Proposal Creation

#### `create-infrastructure-proposal`
```clarity
(create-infrastructure-proposal (title (string-ascii 100)) 
                                (description (string-ascii 500)) 
                                (budget uint)
                                (voting-period uint))
```
Creates a new infrastructure project proposal.

**Parameters:**
- `title`: Project title (5-100 characters)
- `description`: Detailed project description (10-500 characters)
- `budget`: Required funding in micro-STX (minimum 1 STX)
- `voting-period`: Duration in blocks (144-1,008 blocks)

**Requirements:**
- Caller must be an eligible voter
- Budget must meet minimum threshold
- Title and description must meet length requirements

**Returns:** `(ok project-id)` with the new proposal ID

### Voting Process

#### `initiate-voting`
```clarity
(initiate-voting (project-id uint) (voting-period uint))
```
Starts the voting period for a proposal (admin only).

**Parameters:**
- `project-id`: ID of the proposal
- `voting-period`: Duration in blocks

**Returns:** `(ok true)` on success

#### `cast-vote`
```clarity
(cast-vote (project-id uint) (support-proposal bool))
```
Records a voter's decision on a proposal.

**Parameters:**
- `project-id`: ID of the proposal
- `support-proposal`: `true` to vote for, `false` to vote against

**Requirements:**
- Caller must be an eligible voter
- Proposal must be in voting status
- Current block must be within voting period
- Voter must not have already voted

**Returns:** `(ok true)` on success

#### `conclude-voting`
```clarity
(conclude-voting (project-id uint))
```
Finalizes voting and determines the outcome (admin only).

**Parameters:**
- `project-id`: ID of the proposal

**Requirements:**
- Voting period must have ended
- Quorum must be met
- Proposal must be in voting status

**Returns:** `(ok status)` with the final status (approved or rejected)

### Funding and Execution

#### `fund-approved-proposal`
```clarity
(fund-approved-proposal (project-id uint) (amount uint))
```
Allows community members to contribute funds to approved proposals.

**Parameters:**
- `project-id`: ID of the approved proposal
- `amount`: Contribution amount in micro-STX

**Returns:** `(ok true)` on success

#### `execute-approved-proposal`
```clarity
(execute-approved-proposal (project-id uint) (recipient principal))
```
Disburses funds to a verified recipient (admin only).

**Parameters:**
- `project-id`: ID of the approved proposal
- `recipient`: Address to receive funds (must be whitelisted)

**Returns:** `(ok true)` on success

### Administrative Functions

#### `add-authorized-administrator`
```clarity
(add-authorized-administrator (admin principal))
```
Grants administrative privileges (owner only).

#### `remove-authorized-administrator`
```clarity
(remove-authorized-administrator (admin principal))
```
Revokes administrative privileges (owner only).

#### `add-verified-recipient`
```clarity
(add-verified-recipient (recipient principal))
```
Adds a principal to the recipient whitelist (admin only).

#### `remove-verified-recipient`
```clarity
(remove-verified-recipient (recipient principal))
```
Removes a principal from the recipient whitelist (admin only).

#### `deactivate-voter`
```clarity
(deactivate-voter (voter principal))
```
Deactivates a voter's eligibility (admin only).

#### `update-minimum-voting-stake`
```clarity
(update-minimum-voting-stake (new-amount uint))
```
Updates the minimum stake requirement (admin only).

#### `transfer-contract-ownership`
```clarity
(transfer-contract-ownership (new-owner principal))
```
Transfers contract ownership to a new address (owner only).

## Read-Only Functions

### `get-proposal-details`
Returns complete information about a proposal.

### `get-voter-decision`
Returns a voter's decision for a specific proposal.

### `get-voter-details`
Returns voter registration and stake information.

### `get-contribution-amount`
Returns funding contribution for a specific proposal.

### `has-admin-privileges`
Checks if a principal has administrative access.

### `is-verified-recipient`
Checks if a recipient is whitelisted.

### `get-governance-statistics`
Returns contract-wide statistics including total proposals and active voters.

### `is-voting-period-active`
Determines if voting is currently active for a proposal.

### `get-proposal-results`
Returns voting results and quorum status for a proposal.

## Data Structures

### Proposal Structure
```clarity
{
  proposer: principal,
  title: (string-ascii 100),
  description: (string-ascii 500),
  budget: uint,
  voting-start: uint,
  voting-end: uint,
  votes-for: uint,
  votes-against: uint,
  total-voters: uint,
  status: uint,
  created-at: uint
}
```

### Voter Structure
```clarity
{
  stake: uint,
  registration-date: uint,
  is-active: bool
}
```

### Vote Record Structure
```clarity
{
  vote: bool,
  voted-at: uint
}
```

## Usage Workflow

1. **Setup**: Contract owner deploys and configures administrators and verified recipients
2. **Registration**: Community members register as voters by staking STX
3. **Proposal Creation**: Eligible voters create infrastructure proposals
4. **Voting Initiation**: Administrators activate voting periods
5. **Community Voting**: Registered voters cast their votes within the voting window
6. **Vote Conclusion**: Administrators finalize voting after the period ends
7. **Funding**: Community members contribute to approved proposals
8. **Execution**: Administrators disburse funds to verified recipients

## Security Considerations

- All fund transfers use the `stx-transfer?` function with proper error handling
- Access control enforced through owner and administrator checks
- Principal validation prevents zero address interactions
- Quorum requirements ensure adequate community participation
- Whitelist system restricts fund disbursement to verified recipients
- Single-vote enforcement prevents duplicate voting
- String length validation prevents data overflow