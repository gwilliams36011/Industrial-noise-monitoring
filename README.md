# Industrial Noise Monitoring

## Overview

Industrial Noise Monitoring is a comprehensive occupational health platform built on blockchain technology to track workplace noise exposure, hearing protection compliance, and audiometric testing schedules. This decentralized system ensures transparent, immutable records of noise measurements and employee safety compliance.

## Purpose

The platform addresses critical workplace safety needs by:
- **Tracking Noise Exposure**: Real-time monitoring of decibel levels across industrial environments
- **Protecting Worker Health**: Ensuring proper hearing protection usage and compliance
- **Maintaining Records**: Immutable audit trails for OSHA and regulatory compliance
- **Scheduling Testing**: Automated audiometric test scheduling and reminder systems
- **Risk Assessment**: Identifying high-risk zones and employees requiring intervention

## Key Features

### Noise Level Monitoring
- Continuous measurement of ambient noise levels in work zones
- Time-weighted average (TWA) calculations for 8-hour shifts
- Peak exposure tracking and alert systems
- Zone-specific decibel thresholds

### Employee Exposure Tracking
- Individual worker exposure histories
- Cumulative exposure calculations
- Risk categorization based on OSHA standards
- Personal protective equipment (PPE) usage verification

### Compliance Management
- Hearing protection distribution and usage tracking
- Mandatory PPE enforcement in high-noise zones
- Violation recording and management review
- Regulatory compliance reporting

### Audiometric Testing
- Baseline and annual hearing test scheduling
- Test result storage and trend analysis
- Threshold shift detection and alerts
- Medical referral tracking

### Safety Analytics
- Exposure trend analysis across departments
- High-risk zone identification
- Employee risk scoring
- Compliance rate reporting

## Smart Contract Architecture

The system consists of one primary smart contract:

### noise-exposure-monitor
Core contract managing all noise monitoring, exposure tracking, PPE compliance, and audiometric testing functionality.

**Key Functions:**
- Register work zones with noise level thresholds
- Record real-time noise measurements
- Track employee exposure duration
- Manage hearing protection compliance
- Schedule and record audiometric tests
- Generate compliance reports

## Technical Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet test suite with Vitest

## Data Security

- Employee health data encrypted on-chain
- Role-based access control for sensitive information
- Immutable audit trails for compliance verification
- Privacy-preserving exposure calculations

## Compliance Standards

The platform implements and monitors compliance with:
- OSHA 29 CFR 1910.95 (Occupational Noise Exposure)
- NIOSH recommended exposure limits
- Industry-specific safety standards
- Company-specific safety policies

## Benefits

### For Employees
- Transparent exposure tracking
- Proactive health monitoring
- Timely intervention for high-risk exposure
- Protected hearing health records

### For Employers
- Regulatory compliance assurance
- Reduced liability through documentation
- Early identification of safety hazards
- Data-driven safety program optimization

### For Safety Managers
- Centralized monitoring dashboard
- Automated compliance reporting
- Risk assessment tools
- Trend analysis capabilities

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js 16+ for testing
- Git for version control

### Installation

```bash
# Clone the repository
git clone https://github.com/gwilliams36011/Industrial-noise-monitoring.git

# Navigate to project directory
cd Industrial-noise-monitoring

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Deployment

```bash
# Deploy to Devnet
clarinet integrate

# Deploy to Testnet/Mainnet
clarinet deploy --testnet
```

## Usage Examples

### Register a Work Zone
```clarity
(register-zone "Assembly Line A" u85 "Manufacturing Floor")
```

### Record Noise Measurement
```clarity
(record-measurement u1 u92 block-height)
```

### Track Employee Exposure
```clarity
(log-exposure tx-sender u1 u480)
```

### Schedule Audiometric Test
```clarity
(schedule-test tx-sender (+ block-height u52560))
```

## Development Workflow

1. **Contract Development**: Write Clarity contracts in `contracts/` directory
2. **Testing**: Create comprehensive tests in `tests/` directory
3. **Validation**: Run `clarinet check` to validate syntax
4. **Deployment**: Use Clarinet for local and network deployments

## Testing

The project includes comprehensive test coverage for:
- Noise measurement recording and validation
- Exposure calculation accuracy
- PPE compliance verification
- Audiometric test scheduling
- Access control and permissions
- Edge cases and error handling

```bash
npm test
```

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with detailed description

## Roadmap

- [ ] Integration with IoT noise sensors
- [ ] Mobile app for field workers
- [ ] Machine learning for predictive risk assessment
- [ ] Multi-language support for international compliance
- [ ] Advanced analytics dashboard
- [ ] Wearable device integration

## License

This project is licensed under the MIT License - see LICENSE file for details.

## Support

For technical support or questions:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [project wiki]

## Acknowledgments

- OSHA for occupational noise exposure standards
- NIOSH for hearing conservation guidelines
- Stacks Foundation for blockchain infrastructure
- Open-source community for tooling and support

---

**Protecting Worker Hearing Through Blockchain Technology**
