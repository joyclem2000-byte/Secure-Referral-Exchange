# Secure Referral Exchange

A blockchain-based referral management system built on Stacks using Clarity smart contracts. This system provides secure, transparent, and auditable referral request handling with status tracking, SLA management, and document integrity verification.

## Overview

The Secure Referral Exchange enables healthcare providers or organizations to manage referral workflows on-chain, ensuring transparency, accountability, and data integrity throughout the referral lifecycle.

## Features

### Core Capabilities

- **Referral Request Management**: Create and track referral tickets with origin, target specialty, urgency levels, and document checksums
- **Status Auditing**: Comprehensive audit trail for referral lifecycle events (accepted, scheduled, completed)
- **Document Integrity**: Cryptographic checksums ensure attachment authenticity
- **SLA Tracking**: Monitor service level agreements and timelines
- **Immutable Records**: All referral actions are permanently recorded on the blockchain

## Smart Contracts

### 1. referral-ticket

Manages the creation and tracking of referral requests.

**Key Functions:**
- Create new referral tickets with metadata
- Link documents via checksums
- Set urgency and specialty requirements
- Track origin and target information

**Data Stored:**
- Origin provider information
- Target specialty
- Urgency level (routine, urgent, emergency)
- Document checksums for integrity verification
- Creation timestamp

### 2. status-audit

Tracks the complete lifecycle of referral tickets.

**Key Functions:**
- Record status changes (accepted, scheduled, completed)
- Add reason codes for status updates
- Timestamp all transitions
- Query audit history

**Data Stored:**
- Status progression
- Timestamps for each status change
- Reason codes for actions
- Complete audit trail

## Use Cases

1. **Healthcare Referrals**: Primary care to specialist referrals with full audit trails
2. **Inter-Facility Transfers**: Patient transfers between healthcare facilities
3. **Service Coordination**: Multi-party coordination with accountability
4. **Compliance Tracking**: Maintain records for regulatory requirements

## Technical Architecture

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Data Integrity**: SHA-256 checksums for document verification
- **Access Control**: Principal-based authentication
- **State Management**: On-chain data maps and variables

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing)
- Stacks wallet (for deployment)

### Installation

```bash
# Clone the repository
git clone https://github.com/joyclem2000-byte/Secure-Referral-Exchange.git

# Navigate to project directory
cd Secure-Referral-Exchange

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
clarinet test

# Start local console
clarinet console
```

## Project Structure

```
Secure-Referral-Exchange/
├── contracts/
│   ├── referral-ticket.clar
│   └── status-audit.clar
├── tests/
│   ├── referral-ticket.test.ts
│   └── status-audit.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Security Considerations

- All referral data is publicly readable on the blockchain
- Sensitive patient information should NOT be stored on-chain
- Use document checksums to verify off-chain data integrity
- Only authorized principals can create/update referrals
- All actions are immutable and auditable

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run tests and syntax checks
5. Submit a pull request

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions, please open an issue on GitHub.

## Roadmap

- [ ] Enhanced privacy features
- [ ] Multi-signature approvals
- [ ] Integration with external systems
- [ ] Advanced SLA automation
- [ ] Analytics dashboard

---

Built with ❤️ using Clarity on Stacks
