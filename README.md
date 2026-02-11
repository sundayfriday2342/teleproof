
TeleProof is a decentralized blockchain-based system for certifying and verifying healthcare practitioner identities. It provides immutable, transparent records of medical professionals' credentials, licenses, and verification status, enabling secure telemedicine operations.

## Features

- **Practitioner Registration**: Register healthcare professionals with their credentials
- **Identity Verification**: Multi-level verification system for practitioner credentials
- **License Management**: Track and verify medical licenses with expiration dates
- **Specialization Records**: Store and verify medical specializations
- **Verification History**: Maintain immutable audit trails of all verifications
- **Revocation System**: Ability to revoke credentials when necessary
- **Public Verification**: Allow patients and institutions to verify practitioner credentials
- **Status Tracking**: Monitor active, suspended, and revoked practitioner statuses

## Smart Contract Architecture

The TeleProof smart contract implements a comprehensive practitioner verification system with the following key components:

### Data Structures

- **Practitioner Profiles**: Complete professional information including name, license number, specialization
- **Verification Records**: Timestamp-based verification history
- **License Status**: Active monitoring of license validity and expiration
- **Authority Management**: Role-based access control for verifiers

### Core Functions

1. **Registration & Onboarding**
   - Register new practitioners
   - Update practitioner information
   - Assign verification authorities

2. **Verification Operations**
   - Verify practitioner credentials
   - Update verification status
   - Track verification history

3. **License Management**
   - Add and update licenses
   - Check license validity
   - Monitor expiration dates

4. **Query Functions**
   - Get practitioner details
   - Check verification status
   - Retrieve verification history
   - Validate credentials

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (optional, for testing)

### Setup

```bash
# Clone or navigate to project
cd teleproof

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

## Usage

### Register a Practitioner

```clarity
(contract-call? .teleproof register-practitioner 
  "Dr. Jane Smith" 
  "MD123456" 
  "Cardiology" 
  u1735689600)
```

### Verify a Practitioner

```clarity
(contract-call? .teleproof verify-practitioner 
  'SP123... 
  u2 
  "Board certified, credentials verified")
```

### Check Verification Status

```clarity
(contract-call? .teleproof get-practitioner-info 'SP123...)
```

## Security

- Only authorized verifiers can approve practitioners
- Immutable audit trail of all verifications
- Time-stamped records for compliance
- Role-based access control

## License

MIT License

## Contributing

Contributions welcome! Please ensure all contracts pass `clarinet check` before submitting PRs.

## Support

For issues or questions, please open an issue in the repository.
