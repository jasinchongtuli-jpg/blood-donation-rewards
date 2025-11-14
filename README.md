
A blockchain-based system that recognizes and rewards blood donors with verifiable tokens for their life-saving contributions.

## Overview

This smart contract creates a transparent and secure platform for tracking blood donations and distributing recognition tokens to donors. Healthcare facilities can register as authorized centers, verify donations, and issue tokens that acknowledge donors' contributions to society.

## Core Features

### Donor Management
- Register donors with unique identifiers
- Track lifetime donation history
- Monitor reward token balances
- View comprehensive donor statistics

### Blood Bank Authorization
- Whitelist verified healthcare facilities
- Authorize blood collection centers
- Maintain facility reputation scores
- Track facility-level donation statistics

### Donation Verification
- Record verified blood donations with timestamps
- Link donations to specific facilities and donors
- Store blood type and volume information
- Generate immutable donation records

### Token Distribution
- Automatic token rewards for verified donations
- Configurable reward multipliers based on blood type rarity
- Bonus tokens for consistent donors
- Administrative control over reward rates

### Reputation System
- Calculate donor reputation based on consistency
- Track facility performance metrics
- Reward streak bonuses for regular donors
- Lifetime achievement milestones

## Technical Details

### Data Structures

**Donors**: Stores donor information including total donations, tokens earned, registration timestamp, and active status

**Blood Banks**: Manages authorized facilities with verification counts and reputation scores

**Donations**: Immutable records of each donation with complete metadata

**System Configuration**: Administrative parameters for token rewards and system thresholds

### Key Functions

#### Administrative
- `initialize-contract`: Set up initial system parameters
- `add-blood-bank`: Authorize new collection facilities
- `remove-blood-bank`: Revoke facility authorization
- `update-reward-rate`: Adjust token distribution rates

#### Donor Operations
- `register-donor`: Join the network as a new donor
- `update-donor-status`: Modify donor account status
- `get-donor-info`: Retrieve complete donor profile

#### Donation Processing
- `record-donation`: Verify and log new blood donations
- `bulk-record-donations`: Process multiple donations efficiently
- `get-donation-details`: Query specific donation records

#### Analytics
- `get-facility-stats`: View blood bank performance metrics
- `calculate-donor-reputation`: Assess donor reliability scores
- `get-total-network-donations`: System-wide statistics

## Usage

### For Blood Banks

1. Apply for authorization as a verified facility
2. Register donors who visit your center
3. Record donations with accurate blood type and volume data
4. Maintain facility reputation through consistent service

### For Donors

1. Register with the network at any authorized facility
2. Complete blood donations at verified centers
3. Earn recognition tokens automatically
4. Build reputation through regular contributions
5. Track your impact on the community

## Security

- Only authorized blood banks can verify donations
- Contract owner controls facility authorization
- Immutable donation records prevent fraud
- Time-stamped entries ensure chronological accuracy

## Configuration

Default system parameters:
- Base reward: 100 tokens per donation
- Rare blood type multiplier: 1.5x
- Consistency bonus threshold: 5 donations
- Minimum donation volume: 350ml

## Development

Built with Clarity smart contract language for Stacks blockchain.

### Testing

Run contract validation:
```bash
clarinet check
```

### Deployment

Configure network settings in `settings/` directory and deploy through Clarinet.
