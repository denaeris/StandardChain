# StandardChain

A technical standardization voting protocol for specification adoption and industry methodology coordination via stake-weighted consensus mechanisms on the Stacks blockchain.

## Overview

StandardChain enables decentralized governance for technical standards through a transparent, stake-weighted voting system. Organizations and individuals can propose technical specifications, methodologies, or industry standards, and stakeholders vote on their adoption using their staked STX tokens as voting power.

## Features

- **Stake-Weighted Voting**: Voting power is proportional to staked STX tokens
- **Proposal Management**: Create, vote on, and finalize standardization proposals
- **Flexible Governance**: Configurable voting periods and approval thresholds
- **Standard Adoption Tracking**: Permanent record of adopted standards with versioning
- **Category Organization**: Proposals can be categorized for easy organization
- **Transparent Process**: All votes and proposals are recorded on-chain
- **Access Control**: Admin functions for governance parameter adjustments
- **Vote Security**: Single-vote enforcement per proposal per user

## Technical Specifications

### Blockchain Platform
- **Network**: Stacks
- **Language**: Clarity v3
- **Epoch**: Latest

### Key Parameters

| Parameter | Default Value | Description |
|-----------|---------------|-------------|
| Minimum Proposal Stake | 1,000 micro-STX | Required stake to create proposals |
| Voting Period | 1,440 blocks | ~10 days at 10 min/block |
| Approval Threshold | 60% (6,000 basis points) | Required approval rate for passage |

### Proposal Statuses

- **Active (1)**: Proposal is open for voting
- **Passed (2)**: Proposal achieved required threshold
- **Rejected (3)**: Proposal failed to achieve threshold
- **Expired (4)**: Proposal voting period ended

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| 100 | err-owner-only | Action restricted to contract owner |
| 101 | err-not-found | Proposal not found |
| 102 | err-already-voted | User has already voted on this proposal |
| 103 | err-proposal-closed | Proposal voting period has ended |
| 104 | err-invalid-proposal | Invalid proposal state or parameters |
| 105 | err-insufficient-stake | Insufficient staked tokens |
| 106 | err-unauthorized | Unauthorized action |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- Node.js v16+ (optional, for development)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd StandardChain
```

2. Navigate to the contract directory:
```bash
cd StandardChain_contract
```

3. Install dependencies (optional):
```bash
npm install
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Staking Tokens

Stake STX tokens to gain voting power:

```clarity
(contract-call? .StandardChain stake-tokens u5000)
```

### Creating a Proposal

Create a new standardization proposal (requires minimum 1,000 micro-STX staked):

```clarity
(contract-call? .StandardChain create-proposal
  "API Authentication Standard v2.0"
  u"Comprehensive specification for OAuth 2.1 implementation with enhanced security features and best practices for modern web applications."
  "https://standards.example.org/spec/auth-v2.0"
  "Authentication")
```

### Voting on a Proposal

Cast a vote using your staked tokens:

```clarity
;; Vote in favor (true)
(contract-call? .StandardChain vote u1 true)

;; Vote against (false)
(contract-call? .StandardChain vote u1 false)
```

### Finalizing a Proposal

After the voting period ends, anyone can finalize the proposal:

```clarity
(contract-call? .StandardChain finalize-proposal u1)
```

### Unstaking Tokens

Withdraw your staked tokens:

```clarity
(contract-call? .StandardChain unstake-tokens u2000)
```

### Querying Proposal Information

```clarity
;; Get proposal details
(contract-call? .StandardChain get-proposal u1)

;; Check if proposal is active
(contract-call? .StandardChain is-proposal-active u1)

;; Get approval rate
(contract-call? .StandardChain calculate-approval-rate u1)

;; Get user's stake
(contract-call? .StandardChain get-user-stake 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `stake-tokens (amount uint)`
Stake STX tokens to gain voting power in the protocol.
- **Parameters**: `amount` - Number of micro-STX to stake
- **Returns**: `(ok new-stake)` on success
- **Requirements**: User must have sufficient STX balance

#### `unstake-tokens (amount uint)`
Withdraw previously staked tokens.
- **Parameters**: `amount` - Number of micro-STX to unstake
- **Returns**: `(ok remaining-stake)` on success
- **Requirements**: User must have sufficient staked balance

#### `create-proposal (title description specification-url category)`
Create a new standardization proposal.
- **Parameters**:
  - `title` (string-ascii 256) - Proposal title
  - `description` (string-utf8 1024) - Detailed description
  - `specification-url` (string-ascii 256) - URL to full specification
  - `category` (string-ascii 64) - Category classification
- **Returns**: `(ok proposal-id)` on success
- **Requirements**: Proposer must have at least 1,000 micro-STX staked

#### `vote (proposal-id support)`
Cast a vote on an active proposal.
- **Parameters**:
  - `proposal-id` (uint) - ID of the proposal
  - `support` (bool) - true for yes, false for no
- **Returns**: `(ok true)` on success
- **Requirements**:
  - Proposal must be active
  - Voter must have stake > 0
  - Voter has not voted on this proposal previously

#### `finalize-proposal (proposal-id)`
Finalize a proposal after voting period ends.
- **Parameters**: `proposal-id` (uint) - ID of the proposal
- **Returns**: `(ok {status: uint, adopted: bool})` on success
- **Requirements**: Voting period must have ended
- **Effects**: Updates proposal status and creates adopted standard record if passed

#### `cancel-proposal (proposal-id)`
Cancel an active proposal.
- **Parameters**: `proposal-id` (uint) - ID of the proposal
- **Returns**: `(ok true)` on success
- **Requirements**: Caller must be proposal creator or contract owner

### Admin Functions

#### `set-voting-period (new-period uint)`
Update the default voting period for new proposals.
- **Parameters**: `new-period` (uint) - New voting period in blocks
- **Returns**: `(ok true)` on success
- **Requirements**: Caller must be contract owner

#### `set-approval-threshold (new-threshold uint)`
Update the approval threshold for proposal passage.
- **Parameters**: `new-threshold` (uint) - New threshold in basis points (0-10000)
- **Returns**: `(ok true)` on success
- **Requirements**: Caller must be contract owner, threshold <= 10000

### Read-Only Functions

#### `get-proposal (proposal-id uint)`
Retrieve complete proposal information.
- **Returns**: Proposal record or none

#### `get-vote (proposal-id voter)`
Get a specific vote record.
- **Returns**: Vote record or none

#### `get-user-stake (user principal)`
Get user's staking information.
- **Returns**: `{amount: uint, last-update: uint}`

#### `get-proposal-count ()`
Get total number of proposals created.
- **Returns**: Total proposal count

#### `get-voting-period ()`
Get current voting period setting.
- **Returns**: Voting period in blocks

#### `get-approval-threshold ()`
Get current approval threshold.
- **Returns**: Threshold in basis points

#### `calculate-approval-rate (proposal-id)`
Calculate current approval rate for a proposal.
- **Returns**: `(ok rate)` - Rate in basis points (0-10000)

#### `is-proposal-active (proposal-id)`
Check if a proposal is active.
- **Returns**: boolean

#### `get-adopted-standard (standard-id)`
Retrieve information about an adopted standard.
- **Returns**: Standard record or none

## Deployment Guide

### Local Development (Devnet)

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy and interact with the contract:
```clarity
;; Stake tokens
(contract-call? .StandardChain stake-tokens u10000)

;; Create a proposal
(contract-call? .StandardChain create-proposal
  "Test Standard"
  u"Test description"
  "https://example.com/spec"
  "Testing")
```

### Testnet Deployment

1. Configure your testnet settings in `StandardChain_contract/settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deployments apply -p StandardChain_contract/settings/Testnet.toml
```

3. Verify deployment and interact using Stacks Explorer or CLI

### Mainnet Deployment

1. Update mainnet configuration in `StandardChain_contract/settings/Mainnet.toml`

2. Ensure thorough testing on testnet before mainnet deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p StandardChain_contract/settings/Mainnet.toml
```

4. Monitor contract deployment and verify on Stacks Explorer

## Security Notes

### Smart Contract Security

- **Immutable Logic**: Once deployed, contract logic cannot be changed
- **Owner Privileges**: Contract owner can modify voting parameters (voting period, approval threshold)
- **No Token Withdrawal**: Staked tokens are held by the contract; users must unstake to withdraw
- **Single Vote Per User**: Enforced at contract level to prevent double voting
- **No Vote Modification**: Votes cannot be changed once cast
- **Stake Snapshot**: Voting power is based on stake at time of vote

### Best Practices

1. **Audit Before Deployment**: Have the contract audited by security professionals
2. **Test Thoroughly**: Use devnet and testnet extensively before mainnet deployment
3. **Monitor Proposals**: Actively monitor proposal creation and voting activity
4. **Secure Owner Keys**: Contract owner private keys should be stored securely
5. **Gradual Rollout**: Consider starting with lower stakes and shorter voting periods
6. **Parameter Changes**: Document all governance parameter changes on-chain or off-chain

### Known Considerations

- **Stake Lock**: Tokens staked during active votes should ideally remain staked until voting ends (not enforced by contract)
- **Gas Costs**: Large-scale voting may incur significant transaction fees
- **Block Time Variance**: Voting periods are block-based; actual time may vary
- **Front-Running**: Votes are public; final votes may be influenced by earlier votes
- **Centralization Risk**: Large token holders have proportionally more voting power

### Potential Attack Vectors

- **Sybil Attacks**: Mitigated by stake requirement, but wealthy actors can still create multiple identities
- **Last-Minute Voting**: Large stakeholders could wait until end of voting period
- **Governance Capture**: Majority stakeholders could control all decisions
- **Proposal Spam**: Minimum stake requirement mitigates but doesn't eliminate spam

## Development

### Project Structure

```
StandardChain/
├── README.md
└── StandardChain_contract/
    ├── Clarinet.toml
    ├── contracts/
    │   └── StandardChain.clar
    ├── settings/
    │   ├── Devnet.toml
    │   ├── Testnet.toml
    │   └── Mainnet.toml
    ├── package.json
    └── tsconfig.json
```

### Testing

Create test files in the `tests/` directory (to be added):

```bash
clarinet test
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Submit a pull request with detailed description

## License

Please refer to the LICENSE file in the repository for licensing information.

## Support

For questions, issues, or contributions, please open an issue in the repository or contact the development team.

## Changelog

### Version 1.0.0
- Initial release
- Core voting functionality
- Stake-weighted consensus mechanism
- Proposal lifecycle management
- Admin governance controls
- Standard adoption tracking
