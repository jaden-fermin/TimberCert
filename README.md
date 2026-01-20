# TimberCert

A Clarity smart contract for minting NFT certificates for timber batches, providing on-chain verification of origin and sustainable forestry practices on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Data Structures](#data-structures)
- [Error Codes](#error-codes)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

TimberCert enables forestry organizations, certification bodies, and supply chain participants to create verifiable, tamper-proof certificates for timber batches. Each certificate is minted as a non-fungible token (NFT) on the Stacks blockchain, providing transparency and traceability from forest to final product.

The system supports authorized certifiers who can issue certificates attesting to the origin, species, volume, and sustainability status of timber batches. Certificates can be transferred along the supply chain and verified by any party.

## Features

- **NFT-Based Certificates**: Each timber batch certificate is a unique NFT (SIP-009 compatible)
- **Origin Verification**: Records geographic origin and harvest location of timber
- **Sustainability Tracking**: Marks certificates as sustainable with certification standard details
- **Certifier Authorization**: Only approved certifiers can mint new certificates
- **Certificate Revocation**: Certifiers and contract owner can revoke invalid certificates
- **Ownership Transfer**: Certificates can be transferred along the supply chain
- **On-Chain Validation**: Anyone can verify certificate authenticity and status
- **Batch ID Lookup**: Quick lookup of certificates by batch identifier

## Technical Specifications

| Specification | Value |
|---------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Type | Non-Fungible Token (NFT) |
| Token Name | timber-certificate |

### Data Limits

| Field | Type | Max Length |
|-------|------|------------|
| batch-id | string-ascii | 64 characters |
| origin-location | string-ascii | 128 characters |
| species | string-ascii | 64 characters |
| certification-standard | string-ascii | 64 characters |
| volume-cubic-meters | uint | Positive integer |
| harvest-date | uint | Block height or timestamp |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v16 or higher) - For running tests
- [Stacks Wallet](https://www.hiro.so/wallet) - For deployment and interaction

### Setup

1. Clone the repository:
```bash
git clone https://github.com/your-org/TimberCert.git
cd TimberCert
```

2. Install dependencies:
```bash
cd TimberCert_contract
npm install
```

3. Run tests:
```bash
clarinet test
```

4. Check contract syntax:
```bash
clarinet check
```

5. Launch local development console:
```bash
clarinet console
```

## Usage

### Adding a Certifier (Contract Owner Only)

Before certificates can be minted, the contract owner must authorize certifiers:

```clarity
(contract-call? .TimberCert add-certifier 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Minting a Certificate

Authorized certifiers can mint certificates for timber batches:

```clarity
(contract-call? .TimberCert mint-certificate
    "BATCH-2024-001"                    ;; batch-id
    "Pacific Northwest, Oregon, USA"    ;; origin-location
    "Douglas Fir"                       ;; species
    u500                                ;; volume-cubic-meters
    u150000                             ;; harvest-date (block height)
    'SP3FBR2AGK5H9QBDH3EEN6DF8EK8JY7RX8QJ5SVTE  ;; recipient
    true                                ;; is-sustainable
    "FSC-C012345"                        ;; certification-standard
)
```

### Transferring a Certificate

Certificate owners can transfer ownership to new parties:

```clarity
(contract-call? .TimberCert transfer-certificate u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

### Verifying a Certificate

Anyone can verify certificate validity and sustainability:

```clarity
;; Check if certificate is valid (exists and not revoked)
(contract-call? .TimberCert is-certificate-valid u1)

;; Check sustainability status
(contract-call? .TimberCert is-sustainable-timber u1)

;; Get full certificate details
(contract-call? .TimberCert get-certificate u1)
```

### Revoking a Certificate

Certifiers can revoke certificates they issued:

```clarity
(contract-call? .TimberCert revoke-certificate u1)
```

## Contract Functions

### Public Functions

| Function | Description | Access |
|----------|-------------|--------|
| `add-certifier` | Authorize a new certifier | Contract Owner |
| `remove-certifier` | Remove certifier authorization | Contract Owner |
| `mint-certificate` | Create a new timber certificate | Authorized Certifiers |
| `transfer-certificate` | Transfer certificate ownership | Certificate Owner |
| `revoke-certificate` | Revoke an existing certificate | Certifier or Contract Owner |

### Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `is-authorized-certifier` | Check if address is authorized | bool |
| `get-certificate` | Get certificate metadata | optional tuple |
| `get-certificate-by-batch-id` | Lookup certificate by batch ID | optional uint |
| `get-certificate-owner` | Get NFT owner address | optional principal |
| `is-certificate-valid` | Check if certificate is valid | bool |
| `is-sustainable-timber` | Verify sustainability status | bool |
| `get-total-certificates` | Get total certificates minted | uint |
| `get-certifier` | Get certifier of a certificate | optional principal |
| `get-certification-standard` | Get certification standard | optional string |

## Data Structures

### Certificate Metadata

Each certificate stores the following information:

```clarity
{
    batch-id: (string-ascii 64),           ;; Unique batch identifier
    origin-location: (string-ascii 128),   ;; Geographic origin
    species: (string-ascii 64),            ;; Timber species
    volume-cubic-meters: uint,             ;; Volume of timber
    harvest-date: uint,                    ;; Harvest date/block
    certifier: principal,                  ;; Issuing certifier
    owner: principal,                      ;; Current owner
    is-sustainable: bool,                  ;; Sustainability flag
    certification-standard: (string-ascii 64),  ;; Standard (e.g., FSC)
    is-revoked: bool,                      ;; Revocation status
    created-at: uint                       ;; Creation block height
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-NOT-FOUND | Certificate does not exist |
| u102 | ERR-ALREADY-EXISTS | Batch ID already has a certificate |
| u103 | ERR-INVALID-BATCH | Invalid batch data (e.g., zero volume) |
| u104 | ERR-NOT-OWNER | Caller is not the certificate owner |
| u105 | ERR-ALREADY-REVOKED | Certificate has already been revoked |
| u106 | ERR-NOT-CERTIFIER | Caller is not an authorized certifier |

## Deployment

### Testnet Deployment

1. Configure your deployment settings in `settings/Devnet.toml` or `settings/Testnet.toml`

2. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Ensure thorough testing has been completed
2. Configure `settings/Mainnet.toml` with production settings
3. Deploy:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add authorized certifiers:
```clarity
(contract-call? .TimberCert add-certifier 'CERTIFIER_ADDRESS)
```

2. Verify deployment:
```clarity
(contract-call? .TimberCert get-total-certificates)
;; Should return u0
```

## Security Notes

### Access Control

- **Contract Owner**: Set at deployment (`tx-sender`), has full administrative privileges
- **Authorized Certifiers**: Can mint new certificates; must be explicitly added by owner
- **Certificate Owners**: Can only transfer certificates they own

### Security Considerations

1. **Immutable Contract Owner**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is secure and properly managed.

2. **Certifier Management**: Only add trusted, verified certification bodies as authorized certifiers. Regularly audit the certifier list.

3. **Revocation Permanence**: Once a certificate is revoked, it cannot be un-revoked. Exercise caution when revoking certificates.

4. **Batch ID Uniqueness**: Each batch ID can only have one certificate. Ensure batch IDs are properly formatted and unique before minting.

5. **Data Validation**: The contract validates that volume is greater than zero, but other fields (dates, locations) should be validated off-chain before minting.

6. **Transfer Restrictions**: Revoked certificates cannot be transferred, protecting downstream buyers from invalid certificates.

### Audit Recommendations

- Conduct a professional security audit before mainnet deployment
- Implement off-chain monitoring for certificate minting and revocation events
- Maintain a registry of authorized certifiers with contact information
- Establish procedures for certificate disputes and revocations

## License

This project is licensed under the MIT License - see the LICENSE file for details.

---

For questions or support, please open an issue on the GitHub repository.
