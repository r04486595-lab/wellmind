
A decentralized peer-to-peer counseling platform that incentivizes mental health support through blockchain-based wellness tokens.

## Overview

WellMind is a smart contract system built on Stacks that enables:
- **Peer Counseling Network**: Connect individuals seeking support with trained peer counselors
- **Wellness Token Rewards**: Earn tokens for providing quality counseling sessions
- **Reputation System**: Build trust through community ratings and verified sessions
- **Anonymous Support**: Maintain privacy while accessing mental health resources
- **Incentivized Care**: Token-based economy that rewards positive mental health outcomes

## How It Works

### 1. Peer Counselor Registration
- Mental health advocates register as peer counselors
- Submit credentials and areas of expertise
- Stake wellness tokens to demonstrate commitment
- Build reputation through successful sessions

### 2. Session Management
- Individuals seeking support can request sessions
- Match with available peer counselors based on specialties
- Conduct private, secure counseling sessions
- Both parties provide ratings and feedback

### 3. Token Economy
- Counselors earn wellness tokens for completed sessions
- Bonus tokens awarded for high-rated sessions
- Tokens can be used to access premium features
- Community governance through token voting

### 4. Quality Assurance
- Peer review system for counselor performance
- Session completion verification
- Dispute resolution mechanism
- Continuous improvement through feedback

## Smart Contracts

### wellness-token.clar
The main token contract that manages:
- Wellness token minting and distribution
- Peer counselor registration and staking
- Session booking and payment processing
- Reputation scoring and rewards calculation

### peer-counseling.clar
The counseling management contract that handles:
- Session lifecycle management
- Counselor-client matching system
- Rating and feedback collection
- Quality assurance and dispute resolution

## Key Features

### **Decentralized Mental Health Support**
- No central authority controls the platform
- Community-driven quality standards
- Peer-to-peer connection without intermediaries

### **Privacy-Focused Design**
- Anonymous session participation
- Encrypted communication channels
- HIPAA-compliant data handling
- User-controlled data sharing

### **Incentive Alignment**
- Rewards high-quality counseling
- Penalizes poor service through reputation
- Creates sustainable economic model
- Encourages continuous participation

### **Community Governance**
- Token holders vote on platform changes
- Peer review for counselor applications
- Transparent dispute resolution
- Democratic platform evolution

## Contract Functions

### Wellness Token Contract
- `register-counselor`: Register as a peer counselor with credentials
- `stake-tokens`: Stake tokens to demonstrate commitment
- `request-session`: Request a counseling session
- `complete-session`: Mark session as completed
- `mint-rewards`: Mint wellness tokens as session rewards
- `get-counselor-info`: View counselor profile and statistics
- `get-token-balance`: Check wellness token balance

### Peer Counseling Contract
- `create-session`: Create a new counseling session
- `accept-session`: Counselor accepts a session request
- `rate-session`: Provide ratings and feedback after session
- `report-issue`: Report problems or disputes
- `resolve-dispute`: Handle session disputes
- `get-session-history`: View past counseling sessions
- `calculate-reputation`: Compute counselor reputation scores

## Mental Health Focus Areas

The platform supports various mental health specialties:
- **Anxiety and Stress Management**
- **Depression and Mood Disorders**
- **Addiction Recovery Support**
- **Trauma and PTSD Counseling**
- **Relationship and Family Issues**
- **Career and Life Transitions**
- **Grief and Loss Support**
- **Self-Esteem and Confidence Building**

## Getting Started

### For Individuals Seeking Support
1. Create account and receive starter tokens
2. Browse available peer counselors by specialty
3. Book sessions using wellness tokens
4. Participate in confidential counseling
5. Rate your experience to help the community

### For Peer Counselors
1. Register with credentials and expertise areas
2. Stake wellness tokens to join the network
3. Complete profile with availability and rates
4. Accept session requests from individuals
5. Earn tokens and build reputation through quality care

## Development Setup

1. Clone this repository
2. Install Clarinet: `npm install -g @hirosystems/clarinet-cli`
3. Run `clarinet check` to validate contracts
4. Use `clarinet console` for local testing
5. Deploy to testnet for development testing

## Testing

Run the test suite:
```bash
clarinet test
```

Check contract syntax:
```bash
clarinet check
```

Start local development environment:
```bash
clarinet console
```

## Tokenomics

### Token Distribution
- **50%** - Session rewards for peer counselors
- **20%** - Community incentives and referrals  
- **15%** - Platform development and maintenance
- **10%** - Initial user onboarding rewards
- **5%** - Emergency support fund

### Earning Mechanisms
- Complete counseling sessions: 10-50 tokens
- High ratings bonus: up to 25% extra tokens
- Referral rewards: 5 tokens per successful referral
- Community participation: 1-10 tokens for contributions
- Quality assurance: 15 tokens for peer reviews

## Privacy and Security

### Data Protection
- End-to-end encrypted sessions
- Anonymous user identities
- No personally identifiable information stored
- User-controlled data retention policies

### Platform Security
- Multi-signature contract controls
- Time-locked token releases
- Reputation-based access controls
- Regular security audits

## Community Guidelines

### Counselor Standards
- Professional or lived experience in mental health
- Commitment to ethical practice guidelines
- Respect for confidentiality and boundaries
- Continuous learning and skill development

### Platform Values
- **Empathy**: Compassionate support for all users
- **Integrity**: Honest and transparent interactions
- **Inclusivity**: Welcoming to all backgrounds and identities
- **Growth**: Commitment to continuous improvement
- **Community**: Collective responsibility for platform success

## Crisis Resources

**Important Notice**: This platform provides peer support, not emergency mental health services. In crisis situations, please contact:

- **National Suicide Prevention Lifeline**: 988
- **Crisis Text Line**: Text HOME to 741741
- **Emergency Services**: 911
- **National Alliance on Mental Illness**: 1-800-950-6264

## Contributing

We welcome contributions from the mental health and blockchain communities:
- Smart contract improvements and optimizations
- User experience enhancements
- Security audits and testing
- Documentation and educational resources
- Community outreach and adoption

## License

MIT License - see LICENSE file for details.

## Disclaimer

WellMind provides peer support services and should not replace professional mental health treatment. Users should consult qualified mental health professionals for clinical diagnosis and treatment.