
A blockchain-based procurement verification platform that establishes transparency and accountability in supplier-buyer relationships through immutable smart contracts.

## Overview

This system provides a decentralized solution for managing procurement transactions between suppliers and buyers. By leveraging blockchain technology, it creates an auditable trail of procurement activities, reducing opportunities for corruption and ensuring fair business practices.

## Core Functionality

### Supplier Management
- Suppliers register their profiles with business details and verification status
- Each supplier maintains a reputation score based on transaction history
- Registration requires security deposits to ensure commitment

### Procurement Requests
- Buyers create detailed procurement requests with specifications
- Each request includes budget allocation, deadlines, and requirements
- Requests can be in draft, open, awarded, completed, or cancelled states

### Bidding System
- Suppliers submit competitive bids on open procurement requests
- Bids include pricing, delivery timelines, and terms
- Only verified suppliers can participate in bidding

### Contract Execution
- Winning bids are converted into binding procurement contracts
- Funds are held in escrow until delivery confirmation
- Multi-stage verification ensures quality and delivery standards

### Transparency Features
- All transactions are recorded on-chain for public audit
- Dispute resolution mechanism with evidence submission
- Reputation system rewards honest behavior and penalizes violations

## Smart Contract Architecture

The contract manages multiple data structures:
- **Suppliers**: Registration and verification data
- **Procurement Requests**: Buyer requirements and specifications  
- **Bids**: Supplier proposals and pricing
- **Contracts**: Active procurement agreements
- **Deliveries**: Proof of fulfillment and verification
- **Disputes**: Conflict resolution records

## Security Features

- Role-based access control for buyers and suppliers
- Escrow mechanism protects funds during transaction lifecycle
- Deposit requirements prevent spam and ensure accountability
- Reputation scoring system incentivizes honest participation
- Immutable audit trail prevents record tampering

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts

### Installation

```bash
clarinet check
```

### Testing

Run the contract checks:
```bash
clarinet check
```

## Use Cases

1. **Government Procurement**: Public sector agencies can manage vendor relationships transparently
2. **Corporate Supply Chain**: Companies can verify supplier credentials and track orders
3. **International Trade**: Cross-border transactions with built-in verification
4. **Small Business Procurement**: Level playing field for businesses of all sizes

## Benefits

- **Corruption Reduction**: Transparent processes reduce bribery and favoritism
- **Cost Efficiency**: Competitive bidding ensures fair market pricing
- **Accountability**: Immutable records create clear responsibility chains
- **Dispute Resolution**: Built-in mechanisms for fair conflict resolution
- **Performance Tracking**: Reputation system tracks supplier reliability

## Configuration

Settings are managed in `Clarinet.toml` for different network environments (Devnet, Testnet, Mainnet).

## License

MIT
