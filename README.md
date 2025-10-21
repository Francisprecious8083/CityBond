
## Overview

CityBond is a decentralized smart contract system that enables cities and municipalities to issue tokenized bonds for infrastructure projects. This system allows for transparent, efficient, and accessible funding of local development initiatives through blockchain technology.

## Features

### Core Functionality
- **Bond Issuance**: Cities can create bonds with specific terms, maturity dates, and interest rates
- **Tokenization**: Bonds are represented as fungible tokens that can be traded
- **Interest Payments**: Automatic interest distribution to bondholders
- **Principal Repayment**: Structured repayment system at bond maturity
- **Trading Market**: Secondary market for bond token trading
- **Project Tracking**: Link bonds to specific infrastructure projects

### Key Benefits
- **Transparency**: All transactions and bond terms are recorded on-chain
- **Accessibility**: Lower barriers to entry for municipal bond investment
- **Efficiency**: Automated interest payments and settlements
- **Liquidity**: Secondary market trading capabilities
- **Decentralization**: Reduces reliance on traditional financial intermediaries

## Smart Contract Architecture

### Bond Structure
- Unique bond identifier
- Issuer (city/municipality)
- Total bond amount
- Interest rate (annual percentage)
- Maturity date
- Project description
- Current status

### User Roles
- **Bond Issuers**: Cities and municipalities
- **Bond Holders**: Investors who purchase bond tokens
- **Traders**: Users who trade bonds in secondary market

## Technical Implementation

### Data Types
- `uint` for amounts, rates, and timestamps
- `principal` for addresses (issuers, holders)
- `(string-ascii)` for project descriptions and metadata
- `bool` for status flags

### Core Functions
- `issue-bond`: Create a new municipal bond
- `purchase-bond`: Buy bond tokens
- `trade-bond`: Transfer bond tokens between users
- `pay-interest`: Distribute interest payments
- `repay-principal`: Handle bond maturity payments
- `get-bond-info`: Retrieve bond details

## Usage Examples

### For Cities (Bond Issuers)
1. Issue a bond for a new park project
2. Set interest rate and maturity terms
3. Receive funding from investors
4. Make periodic interest payments
5. Repay principal at maturity

### For Investors (Bond Holders)
1. Browse available municipal bonds
2. Purchase bond tokens
3. Receive regular interest payments
4. Trade bonds on secondary market
5. Receive principal repayment at maturity

## Security Features

- Input validation for all parameters
- Access controls for bond management
- Prevention of double-spending
- Automated payment calculations
- Error handling for edge cases

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks blockchain testnet access
- STX tokens for transactions

### Installation
```bash
git clone <repository>
cd CityBond
clarinet check
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## Contract Functions

### Read-Only Functions
- `get-bond-details`: Retrieve bond information
- `get-bond-balance`: Check user's bond token balance
- `get-total-bonds`: Get total number of issued bonds
- `calculate-interest`: Compute interest amounts

### Public Functions
- `issue-bond`: Issue new municipal bond
- `purchase-bond`: Buy bond tokens
- `transfer-bond`: Transfer tokens between users
- `claim-interest`: Collect interest payments
- `repay-bond`: Handle principal repayment

## Error Codes

- `u100`: Invalid bond parameters
- `u101`: Insufficient funds
- `u102`: Bond not found
- `u103`: Unauthorized access
- `u104`: Bond already matured
- `u105`: Invalid interest calculation

## Future Enhancements

- Integration with real-world project tracking
- Multi-signature requirements for large bonds
- Dynamic interest rates based on credit ratings
- Integration with external payment systems
- Advanced trading features (limit orders, etc.)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

## License

This project is licensed under the MIT License.

## Contact

For questions and support, please open an issue on the repository.