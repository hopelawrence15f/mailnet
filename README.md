
A decentralized postal service built on the Stacks blockchain that tokenizes postage and delivery services, creating a transparent and efficient mail delivery system.

## Overview

MailNet revolutionizes traditional postal services by leveraging blockchain technology to:

- **Tokenize Postage**: Convert postal stamps into digital tokens
- **Track Deliveries**: Immutable delivery confirmation on-chain  
- **Manage Mail Items**: Register and track parcels/letters through the system
- **Postal Office Management**: Decentralized network of postal service providers
- **Transparent Pricing**: Dynamic pricing based on weight, distance, and service type

## Features

### Core Functionality
- **Digital Postage Tokens**: Purchase and use tokenized postage stamps
- **Mail Item Registration**: Register letters and parcels with unique tracking IDs
- **Delivery Tracking**: Real-time status updates from pickup to delivery
- **Postal Office Network**: Register and manage postal service locations
- **Service Types**: Support for standard, express, and priority mail
- **Weight-Based Pricing**: Fair pricing based on actual item weight
- **Delivery Confirmation**: Cryptographic proof of delivery

### Smart Contract Features
- Mail item creation and tracking
- Postage token minting and burning
- Postal office registration and management
- Delivery status updates
- Fee collection and distribution
- Service type management

## Architecture

```
MailNet System
├── Postal Offices (Service Providers)
├── Mail Items (Letters/Parcels)
├── Postage Tokens (Digital Stamps)
├── Delivery Tracking (Status Updates)
└── Fee Management (Cost Calculation)
```

## Contract Structure

### Main Contract: `postal-system.clar`

**Data Maps:**
- `mail-items`: Track individual mail pieces
- `postal-offices`: Registered service providers
- `postage-balances`: User postage token balances
- `delivery-history`: Complete delivery records

**Core Functions:**
- `register-postal-office`: Add new service provider
- `create-mail-item`: Register new mail for delivery
- `purchase-postage`: Buy digital postage tokens
- `update-delivery-status`: Track delivery progress
- `confirm-delivery`: Final delivery confirmation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd mailnet
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
clarinet test
```

### Usage Examples

#### Register a Postal Office
```clarity
(contract-call? .postal-system register-postal-office 
    "Downtown Post Office" 
    "123 Main St, City" 
    u100) ;; service fee
```

#### Create Mail Item
```clarity
(contract-call? .postal-system create-mail-item 
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 ;; recipient
    u500 ;; weight in grams
    "express" ;; service type
    u1000) ;; postage amount
```

#### Purchase Postage
```clarity
(contract-call? .postal-system purchase-postage u5000) ;; 5000 postage units
```

## Service Types

| Type | Description | Speed | Cost Multiplier |
|------|-------------|-------|-----------------|
| standard | Regular mail service | 3-5 days | 1.0x |
| express | Expedited delivery | 1-2 days | 1.5x |
| priority | Fastest delivery | Same day | 2.0x |

## Fee Structure

Base fee calculation:
- Weight-based pricing (per gram)
- Service type multiplier
- Distance factor (future enhancement)
- Postal office service fee

## Development

### Project Structure
```
mailnet/
├── contracts/
│   └── postal-system.clar
├── tests/
│   └── postal-system_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing
Run the test suite with:
```bash
clarinet test
```

### Deployment
Deploy to devnet:
```bash
clarinet integrate
```

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Security Considerations

- All mail items are publicly visible on-chain (consider privacy implications)
- Postage tokens have no expiration (design decision)
- Only registered postal offices can update delivery status
- Contract owner controls postal office registration

## Future Enhancements

- Distance-based pricing using oracles
- Insurance for high-value items  
- Multi-signature delivery confirmation
- Integration with physical IoT devices
- Privacy-preserving delivery addresses
- Cross-chain postal services

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Contact

For questions or support, please open an issue on GitHub or contact the development team.

---

**MailNet** - Bringing postal services to the blockchain era 📮✨