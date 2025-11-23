# InfluencerScore

A decentralized reputation oracle for influencer authenticity verification on the Stacks blockchain. This smart contract tracks follower genuineness, engagement metrics, and sponsored content transparency through on-chain verification.

## Overview

InfluencerScore provides a transparent, immutable system for evaluating influencer credibility by combining multiple authenticity metrics into a comprehensive reputation score. The contract enables authorized oracles to verify and update influencer metrics while maintaining a complete audit trail of all verifications.

## Features

- **Influencer Profile Management**: Register and maintain detailed influencer profiles with multiple authenticity metrics
- **Multi-Factor Reputation Scoring**: Calculate weighted reputation scores based on follower genuineness (40%), engagement rate (30%), and transparency (30%)
- **Oracle-Based Verification**: Authorized oracles can update and verify influencer metrics with full accountability
- **Sponsored Content Registry**: Track and verify sponsored content disclosure compliance
- **Verification Audit Trail**: Immutable history of all verification events with timestamps and verifier information
- **Transparency Metrics**: Calculate and track disclosure rates for sponsored content
- **Authentic Follower Analysis**: Monitor ratio of authentic followers to total follower count
- **Configurable Oracle Fees**: Contract owner can adjust verification fees

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 3.0
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Data Structures

#### Influencer Profile
```clarity
{
    follower-genuineness-score: uint,     // Score 0-100 for authentic followers
    engagement-rate: uint,                 // Engagement rate (0-10000 = 0-100.00%)
    sponsored-content-disclosed: uint,     // Count of properly disclosed sponsored posts
    total-sponsored-content: uint,         // Total sponsored posts
    transparency-score: uint,              // Score 0-100 for disclosure transparency
    last-updated: uint,                    // Block height of last update
    verified: bool,                        // Oracle verification status
    total-followers: uint,                 // Total follower count
    authentic-followers: uint              // Estimated authentic follower count
}
```

#### Verification History
```clarity
{
    verifier: principal,
    block-height: uint,
    follower-genuineness: uint,
    engagement-rate: uint,
    transparency-score: uint,
    notes: (string-ascii 256)
}
```

#### Sponsored Content
```clarity
{
    disclosed: bool,
    verification-date: uint,
    platform: (string-ascii 50),
    verifier: principal
}
```

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/blockchain/stacks-cli) (optional, for deployment)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd InfluencerScore
```

2. Navigate to the contract directory:
```bash
cd InfluencerScore_contract
```

3. Verify installation:
```bash
clarinet check
```

4. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### Register as an Influencer

```clarity
(contract-call? .InfluencerScore register-influencer u50000)
```
Registers the caller as an influencer with 50,000 total followers.

### Update Influencer Score (Oracle Only)

```clarity
(contract-call? .InfluencerScore update-influencer-score
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u85  ;; follower-genuineness (85%)
    u650 ;; engagement-rate (6.50%)
    u92  ;; transparency-score (92%)
    u50000  ;; total-followers
    u42500  ;; authentic-followers
    "Monthly verification - metrics improved")
```

### Register Sponsored Content

```clarity
(contract-call? .InfluencerScore register-sponsored-content
    u1      ;; content-id
    true    ;; disclosed
    "Instagram")
```

### Verify Sponsored Content (Oracle Only)

```clarity
(contract-call? .InfluencerScore verify-sponsored-content
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    u1      ;; content-id
    true)   ;; disclosed
```

### Query Influencer Profile

```clarity
(contract-call? .InfluencerScore get-influencer-profile
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Get Reputation Score

```clarity
(contract-call? .InfluencerScore get-reputation-score
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns:
```clarity
{
    overall-score: uint,        // Weighted average of all metrics
    follower-genuineness: uint,
    engagement: uint,
    transparency: uint,
    verified: bool
}
```

### Get Transparency Percentage

```clarity
(contract-call? .InfluencerScore get-transparency-percentage
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns the percentage of properly disclosed sponsored content (e.g., 9550 = 95.50%).

### Get Authentic Follower Percentage

```clarity
(contract-call? .InfluencerScore get-authentic-follower-percentage
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

Returns the percentage of authentic followers (e.g., 8500 = 85.00%).

## Contract Functions Documentation

### Public Functions

#### Influencer Management

**`register-influencer`**
- **Parameters**: `total-followers (uint)`
- **Access**: Anyone
- **Description**: Registers a new influencer profile with initial follower count
- **Returns**: `(ok true)` on success
- **Errors**:
  - `u102` - Profile already exists
  - `u105` - Invalid parameter (zero followers)

**`update-influencer-score`**
- **Parameters**:
  - `influencer (principal)`
  - `follower-genuineness (uint)` - Score 0-100
  - `engagement-rate (uint)` - Rate 0-10000 (0-100.00%)
  - `transparency-score (uint)` - Score 0-100
  - `total-followers (uint)`
  - `authentic-followers (uint)`
  - `notes (string-ascii 256)`
- **Access**: Authorized oracles only
- **Description**: Updates influencer metrics and creates verification record
- **Returns**: `(ok true)` on success
- **Errors**:
  - `u101` - Influencer not found
  - `u103` - Invalid score (exceeds maximum)
  - `u104` - Not authorized
  - `u105` - Invalid parameter

#### Sponsored Content Management

**`register-sponsored-content`**
- **Parameters**:
  - `content-id (uint)`
  - `disclosed (bool)`
  - `platform (string-ascii 50)`
- **Access**: Registered influencers only
- **Description**: Registers a sponsored content post with disclosure status
- **Returns**: `(ok true)` on success
- **Errors**: `u101` - Influencer not found

**`verify-sponsored-content`**
- **Parameters**:
  - `influencer (principal)`
  - `content-id (uint)`
  - `disclosed (bool)`
- **Access**: Authorized oracles only
- **Description**: Verifies and updates sponsored content disclosure status
- **Returns**: `(ok true)` on success
- **Errors**:
  - `u101` - Content or influencer not found
  - `u104` - Not authorized

#### Oracle Management

**`add-oracle`**
- **Parameters**: `oracle (principal)`
- **Access**: Contract owner only
- **Description**: Authorizes a new oracle verifier
- **Returns**: `(ok true)` on success
- **Errors**: `u100` - Owner only

**`remove-oracle`**
- **Parameters**: `oracle (principal)`
- **Access**: Contract owner only
- **Description**: Removes oracle authorization
- **Returns**: `(ok true)` on success
- **Errors**: `u100` - Owner only

**`set-oracle-fee`**
- **Parameters**: `new-fee (uint)`
- **Access**: Contract owner only
- **Description**: Updates the oracle verification fee in microSTX
- **Returns**: `(ok true)` on success
- **Errors**: `u100` - Owner only

### Read-Only Functions

**`get-influencer-profile`**
- **Parameters**: `influencer (principal)`
- **Returns**: Full influencer profile or none

**`get-reputation-score`**
- **Parameters**: `influencer (principal)`
- **Returns**: Calculated reputation metrics with weighted overall score
- **Formula**: `(follower-genuineness * 0.4) + (engagement * 0.3) + (transparency * 0.3)`

**`get-transparency-percentage`**
- **Parameters**: `influencer (principal)`
- **Returns**: Percentage of disclosed sponsored content (basis points)

**`get-verification`**
- **Parameters**: `influencer (principal)`, `verification-id (uint)`
- **Returns**: Historical verification record

**`get-sponsored-content`**
- **Parameters**: `influencer (principal)`, `content-id (uint)`
- **Returns**: Sponsored content record

**`is-authorized-oracle`**
- **Parameters**: `address (principal)`
- **Returns**: Boolean indicating oracle authorization status

**`get-oracle-fee`**
- **Returns**: Current oracle fee in microSTX

**`get-verification-count`**
- **Parameters**: `influencer (principal)`
- **Returns**: Total number of verifications performed

**`get-content-count`**
- **Parameters**: `influencer (principal)`
- **Returns**: Total number of sponsored content items registered

**`get-authentic-follower-percentage`**
- **Parameters**: `influencer (principal)`
- **Returns**: Percentage of authentic followers (basis points)

## Deployment Guide

### Deploy to Devnet (Testing)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy the contract (automatically deployed in console)

3. Test contract functions:
```clarity
(contract-call? .InfluencerScore register-influencer u10000)
```

### Deploy to Testnet

1. Configure testnet settings in `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Deploy to Mainnet

1. Review and update `settings/Mainnet.toml`

2. Ensure thorough testing on testnet

3. Deploy to mainnet:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/)

### Post-Deployment Steps

1. **Add Authorized Oracles**: Call `add-oracle` for each trusted verifier
2. **Set Oracle Fee**: Call `set-oracle-fee` to configure verification costs
3. **Document Contract Address**: Record the deployed contract principal
4. **Verify Contract**: Ensure contract is publicly viewable and verified

## Security Notes

### Access Control

- **Contract Owner**: Only the deploying address has owner privileges
- **Oracle Authorization**: Only explicitly authorized principals can update scores
- **Influencer Self-Management**: Influencers can only register their own content

### Data Validation

- Follower genuineness scores are capped at 100
- Engagement rates are capped at 10000 (100.00%)
- Transparency scores are capped at 100
- Authentic followers cannot exceed total followers
- All metrics include validation checks before storage

### Audit Trail

- Every verification is permanently recorded with verifier identity
- Block height timestamps ensure chronological ordering
- Verification history cannot be modified or deleted
- Content disclosure changes are tracked and auditable

### Best Practices

1. **Oracle Selection**: Only authorize reputable, trusted oracle services
2. **Regular Verification**: Schedule periodic score updates to maintain accuracy
3. **Disclosure Compliance**: Always mark sponsored content truthfully
4. **Fee Management**: Monitor and adjust oracle fees based on network conditions
5. **Multi-Oracle Strategy**: Consider using multiple oracles for critical verifications

### Known Limitations

- Scores are only as accurate as oracle data sources
- No built-in dispute resolution mechanism
- Oracle fee is stored but not currently enforced in verification functions
- No automatic score decay over time (requires manual oracle updates)

### Recommendations

- Implement off-chain monitoring for oracle reliability
- Establish clear criteria for score calculations
- Consider implementing score expiration mechanisms
- Add economic incentives for accurate oracle reporting
- Develop governance mechanisms for oracle management

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action requires contract owner privileges |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-already-exists | Resource already exists (duplicate) |
| u103 | err-invalid-score | Score exceeds valid range |
| u104 | err-not-authorized | Caller lacks required authorization |
| u105 | err-invalid-parameter | Invalid function parameter |

## Contributing

Contributions are welcome! Please ensure:

- All code follows Clarity best practices
- Functions include proper error handling
- Changes are tested thoroughly on devnet/testnet
- Documentation is updated to reflect changes

## License

This project is provided as-is for educational and commercial use.

## Contact

For questions, issues, or oracle authorization requests, please open an issue in the repository.

## Acknowledgments

Built on the Stacks blockchain using Clarity smart contract language.
