# PolicyDAO

Institutional policy governance with administrative consensus on the Stacks blockchain.

## Overview

PolicyDAO is a Clarity smart contract that enables institutional policy governance through multi-administrator consensus voting. The contract provides a transparent and decentralized framework for proposing, voting on, and executing organizational policies with configurable approval thresholds.

## Features

- **Multi-Administrator System**: Support for multiple administrators with equal voting rights
- **Policy Proposal Management**: Administrators can propose policies with titles and detailed descriptions
- **Consensus-Based Voting**: Policies require a configurable threshold of administrator votes to pass
- **Policy Lifecycle Tracking**: Complete tracking of policy status (active, executed, rejected)
- **Vote Recording**: Transparent record of all administrator votes with timestamps
- **Flexible Threshold Configuration**: Contract owner can adjust voting requirements based on administrator count
- **Access Control**: Strict role-based permissions for owners and administrators
- **Immutable Audit Trail**: All proposals, votes, and executions are permanently recorded on-chain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Clarity Version**: 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Contract Architecture

#### Data Structures

**Administrators Map**
- Tracks all authorized administrators
- Key: principal (administrator address)
- Value: bool (authorization status)

**Policies Map**
- Stores all policy proposals
- Key: uint (policy ID)
- Value:
  - `proposer`: principal
  - `title`: string-ascii (max 100 characters)
  - `description`: string-utf8 (max 500 characters)
  - `created-at`: uint (block height)
  - `executed-at`: optional uint (block height)
  - `vote-count`: uint
  - `status`: string-ascii ("active", "executed", "rejected")

**Votes Map**
- Records individual administrator votes
- Key: { policy-id: uint, admin: principal }
- Value: { vote: bool, voted-at: uint }

#### State Variables

- `policy-counter`: Total number of policies created
- `admin-count`: Total number of administrators
- `vote-threshold`: Minimum votes required for policy execution

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/write-smart-contracts/cli-wallet-quickstart)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PolicyDAO
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Verify installation:
```bash
cd PolicyDAO_contract
clarinet --version
```

4. Run tests:
```bash
clarinet test
```

5. Check contract syntax:
```bash
clarinet check
```

## Usage Examples

### Administrator Management

**Add Administrator (Owner Only)**
```clarity
(contract-call? .PolicyDAO add-administrator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

**Remove Administrator (Owner Only)**
```clarity
(contract-call? .PolicyDAO remove-administrator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (ok true)
```

**Check Administrator Status**
```clarity
(contract-call? .PolicyDAO is-administrator 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: true or false
```

### Voting Threshold Configuration

**Set Vote Threshold (Owner Only)**
```clarity
(contract-call? .PolicyDAO set-vote-threshold u3)
;; Sets threshold to 3 votes
;; Returns: (ok true)
```

**Get Current Threshold**
```clarity
(contract-call? .PolicyDAO get-vote-threshold)
;; Returns: (ok u3)
```

### Policy Management

**Propose Policy (Admin Only)**
```clarity
(contract-call? .PolicyDAO propose-policy
    "Security Protocol Update"
    u"Implement enhanced security measures including multi-factor authentication and regular security audits.")
;; Returns: (ok u1) - policy ID
```

**Vote on Policy (Admin Only)**
```clarity
;; Vote in favor
(contract-call? .PolicyDAO vote-on-policy u1 true)
;; Returns: (ok true)

;; Vote against
(contract-call? .PolicyDAO vote-on-policy u1 false)
;; Returns: (ok true)
```

**Execute Policy (Admin Only)**
```clarity
(contract-call? .PolicyDAO execute-policy u1)
;; Executes policy if vote threshold is met
;; Returns: (ok true)
```

**Reject Policy (Admin Only)**
```clarity
(contract-call? .PolicyDAO reject-policy u1)
;; Manually reject a policy
;; Returns: (ok true)
```

### Query Functions

**Get Policy Details**
```clarity
(contract-call? .PolicyDAO get-policy u1)
;; Returns: (some { proposer: ..., title: ..., description: ..., ... })
```

**Get Vote Details**
```clarity
(contract-call? .PolicyDAO get-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
;; Returns: (some { vote: true, voted-at: u12345 })
```

**Get Policy Counter**
```clarity
(contract-call? .PolicyDAO get-policy-counter)
;; Returns: (ok u5) - total policies created
```

**Get Admin Count**
```clarity
(contract-call? .PolicyDAO get-admin-count)
;; Returns: (ok u4) - total administrators
```

## Contract Functions Documentation

### Public Functions

#### Owner-Only Functions

**`add-administrator (new-admin principal)`**
- Adds a new administrator to the system
- Increments admin count
- Error codes: u100 (not owner), u102 (already admin)

**`remove-administrator (admin principal)`**
- Removes an administrator (cannot remove owner)
- Decrements admin count
- Error codes: u100 (not owner or trying to remove owner)

**`set-vote-threshold (new-threshold uint)`**
- Updates the minimum votes required for policy execution
- Threshold must be between 1 and total admin count
- Error codes: u100 (not owner), u108 (invalid threshold)

#### Administrator Functions

**`propose-policy (title (string-ascii 100)) (description (string-utf8 500))`**
- Creates a new policy proposal
- Returns the policy ID
- Error codes: u101 (not admin)

**`vote-on-policy (policy-id uint) (vote-for bool)`**
- Casts a vote on an active policy
- Each admin can vote once per policy
- Error codes: u101 (not admin), u103 (policy not found), u104 (already voted), u105 (policy not active)

**`execute-policy (policy-id uint)`**
- Executes a policy that has met the vote threshold
- Marks policy as executed with timestamp
- Error codes: u101 (not admin), u103 (policy not found), u105 (policy not active), u106 (insufficient votes)

**`reject-policy (policy-id uint)`**
- Manually rejects an active policy
- Error codes: u101 (not admin), u103 (policy not found), u105 (policy not active)

### Read-Only Functions

**`is-administrator (admin principal)`**
- Returns: bool - administrator status

**`get-policy (policy-id uint)`**
- Returns: (optional {...}) - complete policy details

**`get-vote (policy-id uint) (admin principal)`**
- Returns: (optional {...}) - vote record for specific admin

**`get-policy-counter ()`**
- Returns: (response uint) - total policies created

**`get-admin-count ()`**
- Returns: (response uint) - total administrators

**`get-vote-threshold ()`**
- Returns: (response uint) - current voting threshold

**`get-contract-owner ()`**
- Returns: (response principal) - contract owner address

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Function restricted to contract owner |
| u101 | err-not-admin | Function restricted to administrators |
| u102 | err-already-admin | Address is already an administrator |
| u103 | err-policy-not-found | Policy ID does not exist |
| u104 | err-already-voted | Administrator has already voted on policy |
| u105 | err-policy-not-active | Policy is not in active status |
| u106 | err-insufficient-votes | Policy has not reached vote threshold |
| u107 | err-policy-already-executed | Policy has already been executed |
| u108 | err-invalid-threshold | Threshold value is invalid |

## Deployment Guide

### Local Deployment (Clarinet)

1. Start Clarinet console:
```bash
cd PolicyDAO_contract
clarinet console
```

2. Deploy contract:
```clarity
(contract-call? .PolicyDAO get-contract-owner)
```

### Testnet Deployment

1. Configure your Stacks wallet in Clarinet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the contract address for future interactions.

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Prepare deployment configuration:
```bash
clarinet deploy --mainnet
```

3. Confirm transaction and verify deployment

4. Initialize administrators:
```clarity
;; Add initial administrators
(contract-call? '<contract-address>.PolicyDAO add-administrator '<admin-address-1>)
(contract-call? '<contract-address>.PolicyDAO add-administrator '<admin-address-2>)

;; Set appropriate vote threshold
(contract-call? '<contract-address>.PolicyDAO set-vote-threshold u2)
```

## Security Notes

### Access Control

- **Owner Privileges**: Only the contract deployer can add/remove administrators and modify vote thresholds
- **Administrator Privileges**: Only registered administrators can propose, vote, and execute policies
- **Vote Integrity**: Each administrator can vote only once per policy
- **Owner Protection**: The contract owner cannot be removed as an administrator

### Best Practices

1. **Threshold Configuration**: Set vote thresholds appropriate to your admin count to prevent single-point control while maintaining operational efficiency

2. **Administrator Management**:
   - Carefully vet administrators before adding them
   - Regularly review administrator list
   - Remove administrators when roles change

3. **Policy Proposals**:
   - Use clear, descriptive titles
   - Provide comprehensive descriptions
   - Include implementation details when relevant

4. **Voting Discipline**:
   - Review policies thoroughly before voting
   - Vote counts cannot be changed once cast
   - Consider time-sensitive policies carefully

5. **Execution Timing**:
   - Execute policies promptly after reaching threshold
   - Verify policy details before execution
   - Document off-chain implementation steps

### Known Limitations

- **No Vote Retraction**: Votes cannot be changed or withdrawn once cast
- **No Policy Modification**: Policies cannot be edited after creation
- **No Time Locks**: No built-in expiration for policies (implement off-chain if needed)
- **Status Finality**: Executed and rejected policies cannot be reactivated
- **Admin Count Sync**: Removed administrators' votes remain counted on existing policies

### Audit Recommendations

- Verify all administrator addresses before adding
- Monitor policy proposals and voting patterns
- Implement off-chain monitoring for policy execution
- Regularly backup administrator lists and policy states
- Consider multi-signature requirements for critical owner functions in production environments

## Development

### Project Structure

```
PolicyDAO/
├── PolicyDAO_contract/
│   ├── contracts/
│   │   └── PolicyDAO.clar          # Main contract
│   ├── Clarinet.toml                # Clarinet configuration
│   └── package.json                 # Node dependencies
└── README.md                        # This file
```

### Testing

Create test files in `PolicyDAO_contract/tests/`:

```typescript
import { Clarinet, Tx, Chain, Account, types } from 'https://deno.land/x/clarinet@v1.0.0/index.ts';
import { assertEquals } from 'https://deno.land/std@0.90.0/testing/asserts.ts';

Clarinet.test({
    name: "Test add administrator",
    async fn(chain: Chain, accounts: Map<string, Account>) {
        const deployer = accounts.get('deployer')!;
        const wallet1 = accounts.get('wallet_1')!;

        let block = chain.mineBlock([
            Tx.contractCall('PolicyDAO', 'add-administrator',
                [types.principal(wallet1.address)],
                deployer.address)
        ]);

        assertEquals(block.receipts[0].result, '(ok true)');
    }
});
```

### Contributing

Contributions are welcome. Please ensure:
- All tests pass
- Code follows Clarity best practices
- Documentation is updated
- Security implications are considered

## License

Specify your license here (e.g., MIT, Apache 2.0, etc.)

## Support

For issues, questions, or contributions, please open an issue in the repository.

## Version History

- **1.0.0** (Initial Release)
  - Multi-administrator system
  - Policy proposal and voting mechanism
  - Configurable vote thresholds
  - Complete audit trail
  - Read-only query functions
