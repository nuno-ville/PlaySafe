# PlaySafe

Tokenizes toy manufacturing safety reports, using oracle input for on-chain compliance verification.

## Overview

PlaySafe is a Clarity smart contract built on the Stacks blockchain that enables toy manufacturers to tokenize their safety reports as NFTs. The contract integrates oracle-based compliance verification to ensure on-chain transparency and trust in toy safety standards.

## Features

- **Safety Report Tokenization**: Each safety report is minted as a unique NFT on the Stacks blockchain, providing immutable proof of submission
- **Manufacturer Registration**: Built-in manufacturer management system with registration, activation, and deactivation capabilities
- **Oracle-Based Verification**: Designated oracle addresses can verify compliance scores and update report statuses
- **Compliance Scoring System**: Automated compliance status determination based on configurable threshold scores
- **Transferable Reports**: NFT-based reports can be transferred between principals while maintaining data integrity
- **Compliance Rate Tracking**: Real-time tracking of manufacturer compliance rates and report statistics

## Technical Specifications

| Specification | Details |
|---------------|---------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | NFT (Non-Fungible Token) |
| Compliance Threshold | 80/100 |
| Product Name Max Length | 64 characters (ASCII) |
| Product Category Max Length | 32 characters (ASCII) |
| Report Hash | 32-byte buffer |

### Compliance Status Codes

| Status Code | Name | Score Range |
|-------------|------|-------------|
| 0 | PENDING | Awaiting verification |
| 1 | COMPLIANT | >= 80 |
| 2 | NON_COMPLIANT | < 60 |
| 3 | REQUIRES_REVIEW | 60-79 |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks permission |
| u101 | ERR-REPORT-NOT-FOUND | Report ID does not exist |
| u102 | ERR-REPORT-ALREADY-EXISTS | Duplicate report or manufacturer |
| u103 | ERR-INVALID-STATUS | Invalid compliance status |
| u104 | ERR-ORACLE-NOT-SET | Oracle address not configured |
| u105 | ERR-ALREADY-VERIFIED | Report already verified |
| u106 | ERR-INVALID-COMPLIANCE-SCORE | Score exceeds 100 |
| u107 | ERR-MANUFACTURER-NOT-REGISTERED | Manufacturer not in system |
| u108 | ERR-EMPTY-STRING | Empty string provided |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher)
- Stacks wallet for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PlaySafe
```

2. Install dependencies:
```bash
cd PlaySafe_contract
npm install
```

3. Verify the installation:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

## Usage Examples

### Register as a Manufacturer

```clarity
(contract-call? .PlaySafe register-manufacturer "Acme Toy Company")
```

### Submit a Safety Report

```clarity
(contract-call? .PlaySafe submit-safety-report
    "Teddy Bear XL"
    "Plush Toys"
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef)
```

### Oracle: Verify Compliance

```clarity
;; Only callable by designated oracle
(contract-call? .PlaySafe verify-compliance
    u1
    u85
    0xabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcd)
```

### Check Report Compliance Status

```clarity
(contract-call? .PlaySafe get-safety-report u1)
;; Returns report details including compliance-status and compliance-score

(contract-call? .PlaySafe is-report-compliant u1)
;; Returns true if compliant, false otherwise
```

### Transfer a Report

```clarity
(contract-call? .PlaySafe transfer-report u1 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Check Manufacturer Compliance Rate

```clarity
(contract-call? .PlaySafe get-manufacturer-compliance-rate tx-sender)
;; Returns percentage (0-100) or none if not registered
```

## Contract Functions Documentation

### Administrative Functions

#### `set-oracle`
Sets the oracle address for compliance verification.
- **Access**: Contract owner only
- **Parameters**: `new-oracle (principal)`
- **Returns**: `(response bool uint)`

#### `transfer-ownership`
Transfers contract ownership to a new principal.
- **Access**: Contract owner only
- **Parameters**: `new-owner (principal)`
- **Returns**: `(response bool uint)`

#### `deactivate-manufacturer`
Deactivates a manufacturer, preventing new report submissions.
- **Access**: Contract owner only
- **Parameters**: `manufacturer (principal)`
- **Returns**: `(response bool uint)`

#### `reactivate-manufacturer`
Reactivates a previously deactivated manufacturer.
- **Access**: Contract owner only
- **Parameters**: `manufacturer (principal)`
- **Returns**: `(response bool uint)`

### Manufacturer Functions

#### `register-manufacturer`
Registers a new manufacturer in the system.
- **Access**: Public
- **Parameters**: `company-name (string-ascii 64)`
- **Returns**: `(response bool uint)`

#### `submit-safety-report`
Submits a new safety report and mints an NFT.
- **Access**: Registered and active manufacturers only
- **Parameters**:
  - `product-name (string-ascii 64)`
  - `product-category (string-ascii 32)`
  - `report-hash (buff 32)`
- **Returns**: `(response uint uint)` - Returns the new report ID

#### `transfer-report`
Transfers a safety report NFT to another principal.
- **Access**: Report owner only
- **Parameters**:
  - `report-id (uint)`
  - `sender (principal)`
  - `recipient (principal)`
- **Returns**: `(response bool uint)`

### Oracle Functions

#### `verify-compliance`
Verifies and records compliance for a safety report.
- **Access**: Designated oracle only
- **Parameters**:
  - `report-id (uint)`
  - `compliance-score (uint)` - Must be 0-100
  - `notes-hash (buff 32)`
- **Returns**: `(response uint uint)` - Returns the compliance status

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-safety-report` | `report-id (uint)` | `(optional {...})` | Retrieves full report details |
| `get-manufacturer` | `manufacturer (principal)` | `(optional {...})` | Retrieves manufacturer details |
| `get-oracle-verification` | `report-id (uint)` | `(optional {...})` | Retrieves oracle verification record |
| `get-report-count` | None | `uint` | Returns total number of reports |
| `is-report-compliant` | `report-id (uint)` | `bool` | Checks if report is compliant |
| `get-compliance-status-name` | `status (uint)` | `string-ascii` | Returns human-readable status |
| `get-manufacturer-compliance-rate` | `manufacturer (principal)` | `(optional uint)` | Returns compliance percentage |
| `get-oracle` | None | `(optional principal)` | Returns current oracle address |
| `get-contract-owner` | None | `principal` | Returns contract owner |
| `is-manufacturer-active` | `manufacturer (principal)` | `bool` | Checks if manufacturer is active |
| `get-report-owner` | `report-id (uint)` | `(optional principal)` | Returns NFT owner |
| `get-compliance-threshold` | None | `uint` | Returns compliance threshold (80) |

## Deployment Guide

### Local Development (Clarinet Devnet)

1. Start the local devnet:
```bash
cd PlaySafe_contract
clarinet integrate
```

2. Deploy the contract in Clarinet console:
```bash
clarinet console
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:
```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:
```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure mainnet settings in `settings/Mainnet.toml`

2. Ensure sufficient STX for deployment fees

3. Generate and review deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Apply the deployment:
```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

After deploying the contract:

1. **Set Oracle Address**: Call `set-oracle` with your trusted oracle's principal address
2. **Document Contract Address**: Record the deployed contract address for integration
3. **Verify Deployment**: Use read-only functions to confirm contract state

## Security Notes

### Access Control

- **Contract Owner**: Has exclusive rights to set oracle, transfer ownership, and manage manufacturer status
- **Oracle**: Single trusted address authorized to verify compliance scores
- **Manufacturers**: Must be registered and active to submit reports

### Important Considerations

1. **Oracle Trust**: The compliance verification system relies on a single oracle address. Ensure the oracle is operated by a trusted and reliable entity.

2. **Immutable Reports**: Once submitted, report hashes cannot be modified. The off-chain report data referenced by the hash should be stored securely.

3. **Single Verification**: Each report can only be verified once. The `ERR-ALREADY-VERIFIED` error prevents duplicate verifications.

4. **Score Validation**: Compliance scores are validated to be between 0 and 100. Invalid scores are rejected.

5. **Manufacturer Deactivation**: Deactivated manufacturers cannot submit new reports but existing reports remain valid.

6. **NFT Transfers**: When reports are transferred, the manufacturer field is updated to the new owner, but original verification records are preserved.

### Recommended Practices

- Keep the contract owner private key secure and consider multi-sig solutions for production
- Implement off-chain monitoring for oracle verifications
- Maintain secure backups of report data referenced by hashes
- Consider implementing a time-lock for administrative functions in production environments

## Project Structure

```
PlaySafe/
├── README.md
├── .gitignore
└── PlaySafe_contract/
    ├── Clarinet.toml
    ├── package.json
    ├── tsconfig.json
    ├── vitest.config.js
    ├── contracts/
    │   └── PlaySafe.clar
    ├── settings/
    └── tests/
```

## License

See LICENSE file for details.

## Contributing

Contributions are welcome. Please ensure all changes pass the existing test suite and include appropriate test coverage for new functionality.
