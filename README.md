# DemocracyVault

A tamper-proof voting infrastructure for presidential primaries and general elections built on the Stacks blockchain.

## Overview

DemocracyVault is a secure, transparent, and verifiable voting system implemented as a Clarity smart contract on the Stacks blockchain. It provides a complete infrastructure for managing democratic elections, from voter registration to vote counting, ensuring immutability and transparency throughout the entire voting process.

## Features

### Core Functionality
- **Voter Registration Management**: Secure registration and eligibility tracking for voters
- **Multi-Type Elections**: Support for both primary and general elections
- **Candidate Registration**: Complete candidate management system with party affiliation
- **Secure Voting**: One-vote-per-voter enforcement with cryptographic verification
- **Vote Integrity**: SHA-256 hashing for vote verification and tamper detection
- **Real-time Vote Counting**: Transparent and automated vote tallying
- **Election Lifecycle Management**: From creation to finalization with time-based controls

### Administrative Features
- **Role-Based Access Control**: Separate admin and voter permissions
- **Multi-Admin Support**: Distributed administration capabilities
- **Voter Eligibility Management**: Dynamic eligibility updates
- **Election Finalization**: Secure locking of election results

### Security Features
- **Tamper-Proof Records**: All data stored immutably on the blockchain
- **Vote Privacy**: Votes are hashed for verification while maintaining privacy
- **Double-Voting Prevention**: Built-in mechanisms to prevent duplicate votes
- **Time-Bound Voting**: Block-height based voting windows

## Technical Specifications

### Smart Contract Details
- **Blockchain**: Stacks
- **Language**: Clarity (Version 2)
- **Epoch**: 2.5
- **Contract Name**: DemocracyVault

### Data Structures

#### Voter Information
- Voter principal address
- Registration timestamp
- Voter ID (50 character limit)
- District (100 character limit)
- Eligibility status

#### Election Properties
- Unique election ID
- Title (200 character limit)
- Election type (Primary or General)
- Start and end blocks
- Active/Finalized status
- Creator information

#### Candidate Information
- Name (100 character limit)
- Party affiliation (50 character limit)
- Description (500 character limit)
- Registration timestamp
- Active status

### Error Codes
- `u100`: Not authorized
- `u101`: Already registered
- `u102`: Not registered
- `u103`: Election not found
- `u104`: Election not active
- `u105`: Election already exists
- `u106`: Candidate not found
- `u107`: Candidate already exists
- `u108`: Already voted
- `u109`: Invalid election type
- `u110`: Election not ended
- `u111`: Invalid dates
- `u112`: Not eligible
- `u113`: Voter not found

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- [Stacks CLI](https://docs.stacks.co/docs/cli) (optional)
- Node.js and npm (for testing)

### Setup
1. Clone the repository:
```bash
git clone <repository-url>
cd DemocracyVault
```

2. Navigate to the contract directory:
```bash
cd DemocracyVault_contract
```

3. Install dependencies:
```bash
clarinet integrate
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Initialize Contract
```clarity
(contract-call? .DemocracyVault initialize)
```

### Admin Management

#### Add Administrator
```clarity
(contract-call? .DemocracyVault add-admin 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### Remove Administrator
```clarity
(contract-call? .DemocracyVault remove-admin 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Voter Registration

#### Register a New Voter
```clarity
(contract-call? .DemocracyVault register-voter
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    "VOT-123456"
    "District 5")
```

#### Update Voter Eligibility
```clarity
(contract-call? .DemocracyVault update-voter-eligibility
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
    false)
```

### Election Management

#### Create an Election
```clarity
;; Create a primary election
(contract-call? .DemocracyVault create-election
    "2024 Democratic Primary"
    u1  ;; Election type: Primary
    u100000  ;; Start block
    u200000) ;; End block

;; Create a general election
(contract-call? .DemocracyVault create-election
    "2024 Presidential Election"
    u2  ;; Election type: General
    u300000
    u400000)
```

#### Register Candidates
```clarity
(contract-call? .DemocracyVault register-candidate
    u1  ;; Election ID
    "John Doe"
    "Democratic Party"
    "Experienced leader with focus on healthcare and education reform")
```

### Voting

#### Cast a Vote
```clarity
(contract-call? .DemocracyVault cast-vote
    u1  ;; Election ID
    u1) ;; Candidate ID
```

### Election Finalization
```clarity
(contract-call? .DemocracyVault finalize-election u1)
```

## Contract Functions Documentation

### Public Functions

#### Administrative Functions

**initialize()**
- Initializes the contract (one-time setup)
- Sets the deployer as contract owner and first admin
- Returns: `(response bool uint)`

**add-admin(new-admin: principal)**
- Adds a new administrator
- Requires: Admin or owner authorization
- Returns: `(response bool uint)`

**remove-admin(admin: principal)**
- Removes an administrator
- Requires: Owner authorization only
- Returns: `(response bool uint)`

#### Voter Management Functions

**register-voter(voter: principal, voter-id: string-ascii 50, district: string-ascii 100)**
- Registers a new voter with their details
- Requires: Admin authorization
- Returns: `(response bool uint)`

**update-voter-eligibility(voter: principal, eligible: bool)**
- Updates voter's eligibility status
- Requires: Admin authorization
- Returns: `(response bool uint)`

#### Election Management Functions

**create-election(title: string-ascii 200, election-type: uint, start-block: uint, end-block: uint)**
- Creates a new election with specified parameters
- Election types: 1 = Primary, 2 = General
- Requires: Admin authorization
- Returns: `(response uint uint)` - Election ID on success

**register-candidate(election-id: uint, name: string-ascii 100, party: string-ascii 50, description: string-ascii 500)**
- Registers a candidate for a specific election
- Must be done before election starts
- Requires: Admin authorization
- Returns: `(response uint uint)` - Candidate ID on success

**cast-vote(election-id: uint, candidate-id: uint)**
- Casts a vote for a candidate in an election
- Creates SHA-256 hash for vote verification
- Requires: Registered and eligible voter
- Returns: `(response (buff 32) uint)` - Vote hash on success

**finalize-election(election-id: uint)**
- Finalizes an election after voting period ends
- Locks the election results permanently
- Requires: Admin authorization
- Returns: `(response bool uint)`

### Read-Only Functions

**get-voter(voter: principal)**
- Returns voter registration information
- Returns: `(optional tuple)`

**is-admin(principal: principal)**
- Checks if an address is an administrator
- Returns: `bool`

**get-election(election-id: uint)**
- Returns election details
- Returns: `(optional tuple)`

**get-candidate(election-id: uint, candidate-id: uint)**
- Returns candidate information
- Returns: `(optional tuple)`

**get-vote-count(election-id: uint, candidate-id: uint)**
- Returns vote count for a specific candidate
- Returns: `uint`

**has-voter-voted(voter: principal, election-id: uint)**
- Checks if a voter has voted in an election
- Returns: `bool`

**get-vote(voter: principal, election-id: uint)**
- Returns vote details for verification
- Returns: `(optional tuple)`

**get-candidate-count(election-id: uint)**
- Returns total candidates in an election
- Returns: `uint`

**get-election-counter()**
- Returns the current election ID counter
- Returns: `uint`

**verify-vote(voter: principal, election-id: uint)**
- Verifies vote integrity using hash comparison
- Returns: `bool`

**get-election-status(election-id: uint)**
- Returns current election status
- Returns: `string-ascii` - "not-found", "not-started", "active", "ended", or "finalized"

## Deployment Guide

### Local Deployment (Devnet)

1. Start local Stacks node:
```bash
clarinet devnet start
```

2. Deploy contract:
```bash
clarinet deployments apply -p deployments/default.devnet-plan.yaml
```

3. Initialize contract:
```bash
clarinet console
> (contract-call? .DemocracyVault initialize)
```

### Testnet Deployment

1. Configure testnet settings in `settings/Testnet.toml`

2. Get testnet STX from faucet:
```bash
curl -X POST https://stacks-node-api.testnet.stacks.co/extended/v1/faucets/stx \
  -H "Content-Type: application/json" \
  -d '{"address": "YOUR_TESTNET_ADDRESS"}'
```

3. Deploy to testnet:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX balance for deployment

3. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml --mainnet
```

4. Verify deployment on Stacks Explorer

## Security Notes

### Best Practices
1. **Admin Key Management**: Store admin private keys in hardware wallets or secure key management systems
2. **Multi-Signature**: Consider implementing multi-signature requirements for critical operations
3. **Audit Trail**: All actions are permanently recorded on-chain for auditability
4. **Time Windows**: Always set appropriate block heights for election periods
5. **Voter Privacy**: While votes are recorded on-chain, the vote hash provides a layer of privacy

### Security Considerations
- **Immutability**: Once data is written to the blockchain, it cannot be altered
- **Transparency**: All election data and vote counts are publicly visible
- **Access Control**: Only authorized administrators can manage elections and voters
- **Vote Integrity**: SHA-256 hashing ensures votes cannot be tampered with
- **Double-Voting Prevention**: Contract enforces one vote per voter per election

### Potential Risks
1. **Private Key Compromise**: If admin keys are compromised, unauthorized actions could be performed
2. **Block Timing**: Elections depend on block heights, which may vary in timing
3. **Gas Costs**: Voting requires STX for transaction fees
4. **Scalability**: Large-scale elections may face throughput limitations

### Audit Recommendations
- Conduct professional security audit before mainnet deployment
- Test thoroughly on testnet with simulated elections
- Implement monitoring and alerting systems
- Regular review of admin access list
- Periodic verification of vote integrity

## Contributing

Contributions to improve DemocracyVault are welcome. Please ensure:
1. All changes maintain backward compatibility
2. Comprehensive tests are included
3. Documentation is updated
4. Security implications are considered

## License

[License information to be added]

## Support

For issues, questions, or suggestions, please open an issue in the repository or contact the development team.

## Disclaimer

This smart contract is provided as-is. While designed with security in mind, users should conduct their own due diligence and security audits before using in production elections. The developers assume no liability for any issues arising from the use of this contract.