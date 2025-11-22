# ResidentVote

A comprehensive community-driven voting protocol for local improvement projects and residential initiatives. Built on the Stacks blockchain using Clarity smart contracts, ResidentVote enables transparent governance through proposal submission, voting escrow mechanisms, and automated treasury disbursement.

## Overview

ResidentVote empowers residential communities to democratically allocate funds for local improvement projects. Community members stake STX tokens to gain voting power, submit proposals for funding, and vote on initiatives that benefit their neighborhood. The protocol ensures transparent fund management through on-chain governance and automated execution of approved proposals.

## Features

- **Token Staking System**: Stake STX tokens to gain proportional voting power in community decisions
- **Proposal Submission**: Community members can submit detailed proposals for funding local improvement projects
- **Democratic Voting**: Weighted voting system based on staked token amounts with configurable quorum requirements
- **Treasury Management**: Community-funded treasury with transparent contribution tracking
- **Automated Execution**: Automatic disbursement of approved funds to proposal recipients
- **Proposal Lifecycle**: Complete workflow from submission through voting, finalization, and execution
- **Voting Escrow**: Staked tokens remain locked during active participation to ensure skin in the game
- **Quorum Protection**: Minimum participation requirements (20% quorum) to validate proposal outcomes
- **Proposal Cancellation**: Proposers can cancel their proposals before voting concludes

## Technical Specifications

### Blockchain Details
- **Blockchain**: Stacks
- **Language**: Clarity 3
- **Contract Version**: 1.0.0
- **Epoch**: Latest

### Key Parameters
- **Minimum Stake Amount**: 1,000,000 micro-STX (1 STX)
- **Proposal Duration**: 1,440 blocks (approximately 10 days at ~144 blocks/day)
- **Quorum Requirement**: 20% of total voting power
- **Title Length**: Up to 100 ASCII characters
- **Description Length**: Up to 500 UTF-8 characters

### Data Structures

#### Voter Stakes
Tracks staked tokens and voting power for each participant:
- `amount`: Total staked STX amount
- `locked-height`: Block height when tokens were locked

#### Proposals
Complete proposal information:
- `proposer`: Principal who submitted the proposal
- `title`: Proposal title (string-ascii 100)
- `description`: Detailed description (string-utf8 500)
- `recipient`: Beneficiary principal for approved funds
- `amount`: Requested funding amount in micro-STX
- `votes-for`: Total voting power supporting the proposal
- `votes-against`: Total voting power opposing the proposal
- `start-height`: Block height when proposal was created
- `end-height`: Block height when voting concludes
- `executed`: Whether funds have been disbursed
- `active`: Whether proposal is currently accepting votes

#### Votes
Individual vote records per proposal:
- `vote-for`: Boolean indicating support (true) or opposition (false)
- `voting-power`: Voting weight based on staked amount

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ResidentVote
```

2. Navigate to the contract directory:
```bash
cd ResidentVote_contract
```

3. Install dependencies:
```bash
npm install
```

4. Run tests using Clarinet:
```bash
clarinet test
```

5. Start the local development console:
```bash
clarinet console
```

## Usage Examples

### Staking Tokens

Stake STX tokens to gain voting power in the community:

```clarity
;; Stake 5 STX (5,000,000 micro-STX)
(contract-call? .ResidentVote stake-tokens u5000000)
```

### Submitting a Proposal

Create a proposal for community funding:

```clarity
(contract-call? .ResidentVote submit-proposal
  "Community Park Renovation"
  "Upgrade playground equipment and install new benches in the central park. This will benefit all residents and increase property values."
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; recipient address
  u10000000  ;; 10 STX
)
```

### Casting a Vote

Vote on an active proposal:

```clarity
;; Vote in favor of proposal #1
(contract-call? .ResidentVote cast-vote u1 true)

;; Vote against proposal #2
(contract-call? .ResidentVote cast-vote u2 false)
```

### Finalizing a Proposal

After voting period ends, finalize the proposal:

```clarity
(contract-call? .ResidentVote finalize-proposal u1)
```

### Executing an Approved Proposal

Disburse funds for a proposal that passed:

```clarity
(contract-call? .ResidentVote execute-proposal u1)
```

### Contributing to Treasury

Add funds to the community treasury:

```clarity
;; Contribute 20 STX
(contract-call? .ResidentVote contribute-to-treasury u20000000)
```

### Unstaking Tokens

Withdraw staked tokens when not actively voting:

```clarity
;; Unstake 2 STX
(contract-call? .ResidentVote unstake-tokens u2000000)
```

## Contract Functions Documentation

### Public Functions

#### stake-tokens
```clarity
(stake-tokens (amount uint))
```
Stake STX tokens to gain voting power. Minimum stake is 1 STX.

**Parameters:**
- `amount`: Amount of micro-STX to stake

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-amount` (u107): Amount below minimum stake requirement

---

#### unstake-tokens
```clarity
(unstake-tokens (amount uint))
```
Withdraw previously staked tokens. Cannot unstake more than current stake.

**Parameters:**
- `amount`: Amount of micro-STX to unstake

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): No stake found for caller
- `err-invalid-amount` (u107): Amount exceeds current stake

---

#### submit-proposal
```clarity
(submit-proposal (title (string-ascii 100))
                 (description (string-utf8 500))
                 (recipient principal)
                 (amount uint))
```
Submit a new proposal for community funding. Requires minimum stake.

**Parameters:**
- `title`: Proposal title (max 100 ASCII characters)
- `description`: Detailed description (max 500 UTF-8 characters)
- `recipient`: Principal address to receive funds if approved
- `amount`: Requested funding in micro-STX

**Returns:** `(ok proposal-id)` with new proposal ID

**Errors:**
- `err-insufficient-stake` (u108): Caller has insufficient stake
- `err-invalid-amount` (u107): Requested amount is zero

---

#### cast-vote
```clarity
(cast-vote (proposal-id uint) (vote-for bool))
```
Cast a vote on an active proposal. Voting power equals staked amount.

**Parameters:**
- `proposal-id`: ID of the proposal to vote on
- `vote-for`: true to support, false to oppose

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-proposal-not-active` (u104): Proposal is not accepting votes
- `err-proposal-ended` (u109): Voting period has ended
- `err-already-voted` (u103): Caller already voted on this proposal
- `err-insufficient-stake` (u108): Caller has no stake

---

#### finalize-proposal
```clarity
(finalize-proposal (proposal-id uint))
```
Finalize a proposal after voting period ends. Marks proposal as inactive.

**Parameters:**
- `proposal-id`: ID of the proposal to finalize

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-proposal-not-active` (u104): Proposal already finalized
- `err-proposal-active` (u110): Voting period has not ended

---

#### execute-proposal
```clarity
(execute-proposal (proposal-id uint))
```
Execute an approved proposal by disbursing funds to the recipient. Requires quorum and majority approval.

**Parameters:**
- `proposal-id`: ID of the proposal to execute

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-proposal-active` (u110): Proposal not finalized
- `err-already-executed` (u106): Proposal already executed
- `err-proposal-not-passed` (u105): Insufficient votes or failed quorum
- `err-invalid-amount` (u107): Treasury has insufficient funds

---

#### contribute-to-treasury
```clarity
(contribute-to-treasury (amount uint))
```
Contribute STX tokens to the community treasury.

**Parameters:**
- `amount`: Amount of micro-STX to contribute

**Returns:** `(ok true)` on success

**Errors:**
- `err-invalid-amount` (u107): Amount is zero

---

#### cancel-proposal
```clarity
(cancel-proposal (proposal-id uint))
```
Cancel an active proposal. Only callable by the original proposer before voting ends.

**Parameters:**
- `proposal-id`: ID of the proposal to cancel

**Returns:** `(ok true)` on success

**Errors:**
- `err-not-found` (u101): Proposal does not exist
- `err-unauthorized` (u102): Caller is not the proposer
- `err-proposal-not-active` (u104): Proposal already finalized
- `err-proposal-ended` (u109): Voting period has ended

---

### Read-Only Functions

#### get-proposal
```clarity
(get-proposal (proposal-id uint))
```
Retrieve complete proposal details.

**Returns:** `(optional proposal-data)` or none if not found

---

#### get-voter-stake
```clarity
(get-voter-stake (voter principal))
```
Get staking information for a specific voter.

**Returns:** `(optional stake-data)` or none if no stake exists

---

#### get-vote
```clarity
(get-vote (proposal-id uint) (voter principal))
```
Retrieve vote details for a specific voter on a proposal.

**Returns:** `(optional vote-data)` or none if no vote exists

---

#### get-proposal-count
```clarity
(get-proposal-count)
```
Get total number of proposals submitted.

**Returns:** `(ok uint)` with proposal count

---

#### get-treasury-balance
```clarity
(get-treasury-balance)
```
Get current treasury balance available for proposals.

**Returns:** `(ok uint)` with balance in micro-STX

---

#### get-total-voting-power
```clarity
(get-total-voting-power)
```
Get total voting power from all staked tokens.

**Returns:** `(ok uint)` with total voting power

---

#### get-contribution
```clarity
(get-contribution (contributor principal))
```
Get total contributions made by a specific principal.

**Returns:** `(ok uint)` with contribution amount

---

#### has-proposal-passed
```clarity
(has-proposal-passed (proposal-id uint))
```
Check if a proposal has met quorum and received majority approval.

**Returns:** `(ok bool)` indicating pass status

---

#### get-proposal-status
```clarity
(get-proposal-status (proposal-id uint))
```
Get comprehensive status information for a proposal.

**Returns:** `(ok status-data)` with active, executed, vote counts, and end status

**Errors:**
- `err-not-found` (u101): Proposal does not exist

---

## Deployment Guide

### Local Development (Devnet)

1. Configure deployment settings in `ResidentVote_contract/settings/Devnet.toml`

2. Start Clarinet console:
```bash
clarinet console
```

3. Deploy the contract:
```clarity
::deploy_contracts
```

4. Interact with deployed contract using the console

### Testnet Deployment

1. Configure testnet settings in `ResidentVote_contract/settings/Testnet.toml`

2. Ensure you have testnet STX in your deployer wallet

3. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

4. Verify deployment on [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Review and configure `ResidentVote_contract/settings/Mainnet.toml`

2. Audit the contract thoroughly before mainnet deployment

3. Ensure deployer wallet has sufficient STX for deployment fees

4. Deploy to mainnet:
```bash
clarinet deployments apply -p mainnet
```

5. Verify on [Stacks Explorer](https://explorer.stacks.co/)

## Security Considerations

### Security Features

- **Access Control**: Proposal cancellation restricted to original proposer
- **Vote Integrity**: Each voter can only vote once per proposal
- **Stake Requirements**: Minimum stake requirement prevents spam proposals
- **Quorum Protection**: 20% quorum ensures sufficient community participation
- **Time Locks**: Fixed voting periods prevent premature execution
- **State Validation**: Comprehensive checks prevent double-execution and invalid state transitions
- **Treasury Protection**: Execution validates sufficient treasury balance before disbursement

### Best Practices

1. **Stake Carefully**: Only stake amounts you can afford to lock during voting periods
2. **Verify Recipients**: Always verify proposal recipient addresses before voting
3. **Monitor Proposals**: Review proposal details thoroughly before casting votes
4. **Check Treasury**: Ensure treasury has sufficient funds before submitting large funding requests
5. **Understand Quorum**: Proposals require 20% participation and >50% approval to pass
6. **Track Voting Periods**: Votes must be cast before the ~10-day voting period ends

### Known Limitations

- **No Vote Delegation**: Voters cannot delegate their voting power to others
- **Fixed Parameters**: Quorum percentage and voting duration are immutable after deployment
- **No Partial Unstaking During Votes**: Voters cannot reduce stake while actively participating
- **No Proposal Updates**: Proposals cannot be modified after submission (only cancelled)
- **Treasury Dependency**: Proposal execution requires pre-funded treasury

### Audit Status

This contract has not undergone a formal security audit. Users should:
- Conduct their own security review before deploying to mainnet
- Start with small treasury amounts during initial usage
- Monitor contract activity regularly
- Consider engaging professional auditors for production deployments

## Error Codes Reference

| Code | Error Name | Description |
|------|------------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-unauthorized | Caller lacks permission for this operation |
| u103 | err-already-voted | Caller has already voted on this proposal |
| u104 | err-proposal-not-active | Proposal is not accepting votes |
| u105 | err-proposal-not-passed | Proposal failed to meet quorum or majority |
| u106 | err-already-executed | Proposal has already been executed |
| u107 | err-invalid-amount | Amount is invalid (too low, too high, or zero) |
| u108 | err-insufficient-stake | Caller has insufficient staked tokens |
| u109 | err-proposal-ended | Voting period has concluded |
| u110 | err-proposal-active | Proposal is still active (cannot execute) |
| u111 | err-already-disbursed | Funds already disbursed |

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Write tests for new functionality
4. Ensure all tests pass (`clarinet test`)
5. Commit your changes (`git commit -m 'Add new feature'`)
6. Push to the branch (`git push origin feature/your-feature`)
7. Open a Pull Request

## License

This project is licensed under the terms specified in the repository license file.

## Support

For questions, issues, or suggestions:
- Open an issue on the GitHub repository
- Review existing documentation in the `ResidentVote_contract` directory
- Check Clarity language documentation at [clarity-lang.org](https://clarity-lang.org)

## Acknowledgments

Built with:
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks Blockchain](https://www.stacks.co/) - Bitcoin L2 for smart contracts
- [Clarity](https://clarity-lang.org/) - Decidable smart contract language
