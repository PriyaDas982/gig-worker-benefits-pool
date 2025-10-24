# Gig Worker Benefits Pool

A portable benefits system for gig economy workers providing health insurance, retirement savings, and paid leave across multiple platforms.

## Overview

The Gig Worker Benefits Pool is a decentralized smart contract system that enables gig economy workers to access comprehensive benefits traditionally only available to full-time employees. By pooling contributions from workers and platforms, the system creates a portable benefits infrastructure that follows workers across different gig platforms.

## Key Features

### Worker-Centric Benefits
- **Health Insurance**: Group purchasing power for lower premiums than individual plans
- **Retirement Savings**: Tax-advantaged accounts with employer contribution matching
- **Paid Leave**: Sick days, parental leave, and vacation time based on hours worked
- **Emergency Assistance**: Grants for unexpected hardships (medical bills, car repairs)
- **Skills Training**: Education programs to advance careers or transition to new fields

### Platform Features
- **Automatic Deductions**: Benefit contributions collected as percentage of earnings
- **Platform Matching**: Matching contributions from gig platforms based on activity
- **Cross-Platform Aggregation**: Unified benefit account across multiple platforms
- **Progressive Contribution Tiers**: Higher earners support lower-income workers
- **Hours Tracking**: Total hours worked and earnings tracked for eligibility

### Collective Power
- **Unified Voice**: Collective bargaining power through membership scale
- **Better Terms**: Negotiate improved conditions with platforms
- **Benefit Portability**: Benefits follow workers between jobs and platforms

## Smart Contracts

### contribution-collector
Manages all contribution flows including:
- Worker contributions from platform payments
- Platform matching contributions
- Progressive tier calculations
- Cross-platform aggregation
- Tax-advantaged account management
- Annual statement generation

### benefits-administrator
Administers benefits delivery including:
- Health insurance plan management
- Retirement account investment options
- Paid leave program coordination
- Emergency assistance grants
- Skills training program funding
- Collective action facilitation

## How It Works

1. **Worker Signs Up**: Creates account linked to gig platform profiles
2. **Automatic Contributions**: Percentage deducted from each payment
3. **Platform Matching**: Platforms contribute based on worker hours
4. **Benefit Eligibility**: Hours and contributions determine coverage levels
5. **Access Benefits**: Workers use accumulated benefits as needed
6. **Portability**: Benefits remain accessible across platform changes

## Technology Stack

- **Blockchain**: Stacks (Bitcoin L2)
- **Smart Contracts**: Clarity
- **Development**: Clarinet

## Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet for testing

### Installation
```bash
git clone <repository-url>
cd gig-worker-benefits-pool
clarinet check
```

### Testing
```bash
clarinet test
```

## Contributing

Contributions are welcome! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.
