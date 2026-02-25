## Overview

StageDAO enables communities to collaboratively fund, propose, and vote on theater productions. Members can contribute STX tokens to fund plays, submit production proposals, and participate in democratic decision-making about which productions receive funding.

## Key Features

### 🎭 Production Proposals
- Theater creators can submit detailed production proposals
- Each proposal includes funding requirements, description, and timeline
- Proposals require community approval before funding

### 💰 Community Funding
- Members contribute STX tokens to the DAO treasury
- Funded productions are selected through democratic voting
- Transparent fund allocation and tracking

### 🗳️ Democratic Governance
- Token-weighted voting on production proposals
- Minimum vote thresholds for proposal approval
- Vote delegation and participation tracking

### 📊 Treasury Management
- Secure fund storage and allocation
- Transparent financial tracking
- Emergency fund withdrawal protections

## Contract Architecture

### Core Components

1. **Member Management**
   - Member registration and contribution tracking
   - Voting power calculation based on contributions
   - Membership status and rewards

2. **Proposal System**
   - Production proposal submission and storage
   - Proposal lifecycle management (pending → voting → approved/rejected)
   - Detailed proposal metadata and requirements

3. **Voting Mechanism**
   - Democratic voting on proposals
   - Vote weight calculation
   - Voting period management

4. **Treasury Operations**
   - Fund collection and storage
   - Approved fund distribution
   - Financial transparency and auditing

## Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX tokens for participation
- Clarinet for development

### Development Setup

1. Clone this repository
2. Install Clarinet: `curl -L https://github.com/hirosystems/clarinet/releases/download/v2.9.0/clarinet-macos-x64.tar.gz | tar xz`
3. Run `clarinet check` to verify contracts
4. Run `clarinet console` for interactive testing

### Usage

#### For Theater Creators
1. Join the DAO by contributing STX tokens
2. Submit production proposals with detailed requirements
3. Campaign for community support
4. Receive funding upon proposal approval

#### For Community Members
1. Contribute STX tokens to join the DAO
2. Review and discuss production proposals
3. Vote on proposals you want to support
4. Attend funded productions and events

#### For Investors
1. Contribute larger amounts for greater voting power
2. Help guide the DAO's strategic direction
3. Support high-quality theater productions
4. Participate in governance decisions

## Smart Contract Functions

### Public Functions
- `join-dao(amount)` - Join DAO with STX contribution
- `submit-proposal(title, description, amount, timeline)` - Submit production proposal
- `vote-on-proposal(proposal-id, vote)` - Vote on proposals
- `distribute-funds(proposal-id)` - Distribute funds to approved proposals
- `withdraw-contribution()` - Withdraw contributions (with restrictions)

### Read-Only Functions
- `get-member-info(member)` - Get member details and voting power
- `get-proposal-details(proposal-id)` - Get proposal information
- `get-voting-results(proposal-id)` - Get current voting status
- `get-dao-stats()` - Get overall DAO statistics
- `get-treasury-balance()` - Get current treasury balance

## Governance Model

### Proposal Lifecycle
1. **Submission** - Creator submits proposal with details
2. **Review Period** - 7 days for community review and discussion
3. **Voting Period** - 14 days for member voting
4. **Execution** - Approved proposals receive funding automatically

### Voting Requirements
- Minimum 20% member participation required
- Simple majority (>50%) approval needed
- Voting power proportional to STX contribution
- Vote delegation available for inactive members

### Treasury Management
- 10% reserve fund maintained for operations
- Maximum 40% of treasury per single proposal
- Emergency withdrawal requires 67% supermajority
- Transparent fund tracking and reporting

## Security Features

- Multi-signature emergency controls
- Time-locked fund withdrawals
- Proposal validation and sanity checks
- Member contribution limits and verification
- Vote manipulation protection

## Future Enhancements

- NFT ticketing integration
- Revenue sharing for successful productions
- Cross-chain theater DAO collaboration
- Artist reputation and portfolio system
- Decentralized streaming and recording rights

## Contributing

We welcome contributions to improve StageDAO! Please:
1. Fork the repository
2. Create feature branches
3. Submit pull requests with clear descriptions
4. Follow Clarity coding standards
5. Include comprehensive tests

## License

This project is open source and available under the MIT License.

## Community

- Discord: [StageDAO Community](https://discord.gg/stagedao)
- Twitter: [@StageDAO](https://twitter.com/stagedao)
- Website: [stagedao.org](https://stagedao.org)
- Forum: [forum.stagedao.org](https://forum.stagedao.org)

---

*Building the future of decentralized theater, one production at a time.*