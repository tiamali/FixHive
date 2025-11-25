# FixHive Smart Contract

A decentralized service marketplace built on the Stacks blockchain using Clarity smart contracts. FixHive connects customers who need tasks completed with service providers who can fulfill those requests.

## Overview

FixHive is a trustless service marketplace where:
- **Customers** post service requests with budgets held in escrow
- **Service Providers** bid on requests and complete tasks
- **Smart Contract** handles escrow, payments, and dispute resolution
- **Platform** charges a small fee (default 5%) on completed transactions

## Features

### Core Functionality
- ✅ Service request creation with automatic escrow
- ✅ Provider registration and profile management
- ✅ Competitive bidding system
- ✅ Multi-stage workflow (Open → Assigned → In Progress → Completed)
- ✅ Secure payment release with platform fee deduction
- ✅ Provider rating system
- ✅ Request cancellation (for unassigned requests)
- ✅ Escrow refunds

### Security Features
- 🔒 Authorization checks on all critical functions
- 🔒 Escrow protection for customer funds
- 🔒 Status validation to prevent workflow violations
- 🔒 Owner-only administrative functions
- 🔒 Input validation on all parameters

## Contract Architecture

### Data Structures

#### Service Requests
```clarity
{
  customer: principal,
  provider: (optional principal),
  title: (string-ascii 100),
  description: (string-ascii 500),
  category: (string-ascii 50),
  budget: uint,
  status: uint,
  created-at: uint,
  completed-at: (optional uint)
}
```

#### Provider Profiles
```clarity
{
  name: (string-ascii 50),
  skills: (string-ascii 200),
  rating: uint,
  completed-jobs: uint,
  active: bool
}
```

#### Request Bids
```clarity
{
  bid-amount: uint,
  message: (string-ascii 300),
  timestamp: uint
}
```

### Status Codes
- `1` - Open (accepting bids)
- `2` - Assigned (provider selected)
- `3` - In Progress (work started)
- `4` - Completed (work finished)
- `5` - Cancelled (request cancelled)
- `6` - Disputed (under dispute)

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet with STX tokens
- Node.js (for testing tools)

### Setup

1. Clone the repository:
```bash
git clone https://github.com/yourusername/fixhive.git
cd fixhive
```

2. Initialize Clarinet project:
```bash
clarinet new fixhive
cd fixhive
```

3. Copy the contract file:
```bash
cp path/to/fixhive.clar contracts/fixhive.clar
```

4. Check the contract:
```bash
clarinet check
```

## Usage Guide

### For Customers

#### 1. Create a Service Request
```clarity
(contract-call? .fixhive create-service-request
  "Fix my leaky faucet"
  "Kitchen faucet dripping constantly, needs repair"
  "Plumbing"
  u1000000) ;; 1 STX in micro-STX
```

#### 2. Review Bids
```clarity
(contract-call? .fixhive get-bid u1 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

#### 3. Assign a Provider
```clarity
(contract-call? .fixhive assign-provider
  u1 ;; request-id
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7) ;; provider address
```

#### 4. Release Payment (after completion)
```clarity
(contract-call? .fixhive release-payment u1)
```

#### 5. Rate the Provider
```clarity
(contract-call? .fixhive rate-provider
  'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7
  u5) ;; rating out of 5
```

### For Service Providers

#### 1. Register as a Provider
```clarity
(contract-call? .fixhive register-provider
  "John's Plumbing"
  "Plumbing, HVAC, General Repairs")
```

#### 2. Submit a Bid
```clarity
(contract-call? .fixhive submit-bid
  u1 ;; request-id
  u800000 ;; bid amount (0.8 STX)
  "Experienced plumber. Can complete in 2 hours.")
```

#### 3. Start Work (after being assigned)
```clarity
(contract-call? .fixhive start-work u1)
```

#### 4. Mark as Complete
```clarity
(contract-call? .fixhive complete-request u1)
```

## Function Reference

### Read-Only Functions

#### `get-service-request`
Returns details of a service request.
```clarity
(get-service-request (request-id uint))
```

#### `get-provider-profile`
Returns a provider's profile information.
```clarity
(get-provider-profile (provider principal))
```

#### `get-bid`
Returns bid details for a specific provider on a request.
```clarity
(get-bid (request-id uint) (provider principal))
```

#### `get-escrow-balance`
Returns the escrow balance for a request.
```clarity
(get-escrow-balance (request-id uint))
```

#### `get-platform-fee-percentage`
Returns the current platform fee percentage.
```clarity
(get-platform-fee-percentage)
```

#### `get-request-counter`
Returns the total number of requests created.
```clarity
(get-request-counter)
```

### Public Functions

#### `create-service-request`
Creates a new service request with escrow.
```clarity
(create-service-request
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category (string-ascii 50))
  (budget uint))
```
**Returns:** `(ok request-id)` or error

#### `register-provider`
Registers a new service provider.
```clarity
(register-provider
  (name (string-ascii 50))
  (skills (string-ascii 200)))
```
**Returns:** `(ok true)` or error

#### `submit-bid`
Submits a bid on an open request.
```clarity
(submit-bid
  (request-id uint)
  (bid-amount uint)
  (message (string-ascii 300)))
```
**Returns:** `(ok true)` or error

#### `assign-provider`
Assigns a provider to a request (customer only).
```clarity
(assign-provider (request-id uint) (provider principal))
```
**Returns:** `(ok true)` or error

#### `start-work`
Marks a request as in-progress (assigned provider only).
```clarity
(start-work (request-id uint))
```
**Returns:** `(ok true)` or error

#### `complete-request`
Marks a request as completed (assigned provider only).
```clarity
(complete-request (request-id uint))
```
**Returns:** `(ok true)` or error

#### `release-payment`
Releases escrow payment to provider (customer only).
```clarity
(release-payment (request-id uint))
```
**Returns:** `(ok true)` or error

#### `cancel-request`
Cancels an unassigned request and refunds escrow (customer only).
```clarity
(cancel-request (request-id uint))
```
**Returns:** `(ok true)` or error

#### `rate-provider`
Rates a provider (1-5 stars).
```clarity
(rate-provider (provider principal) (rating uint))
```
**Returns:** `(ok true)` or error

#### `set-platform-fee`
Updates the platform fee (contract owner only).
```clarity
(set-platform-fee (new-fee uint))
```
**Returns:** `(ok true)` or error

## Workflow

```
1. Customer creates request → Funds locked in escrow → Status: OPEN
                                      ↓
2. Providers submit bids → Customer reviews bids
                                      ↓
3. Customer assigns provider → Status: ASSIGNED
                                      ↓
4. Provider starts work → Status: IN_PROGRESS
                                      ↓
5. Provider completes work → Status: COMPLETED
                                      ↓
6. Customer releases payment → Funds distributed (95% provider, 5% platform)
                                      ↓
7. Customer rates provider → Rating updated
```

### Alternative Paths

**Cancellation:**
```
Request created → Status: OPEN → Customer cancels → Refund issued
```

**Dispute:**
```
Request in progress → Issue arises → Status: DISPUTED → Resolution required
```

## Security

### Authorization Checks
- Only customers can assign providers and release payments
- Only assigned providers can start work and complete requests
- Only contract owner can modify platform fees

### Escrow Protection
- Funds are locked when request is created
- Funds can only be released to the assigned provider or refunded to customer
- No direct withdrawal function exists

### Input Validation
- Budget amounts must be greater than zero
- Ratings must be between 1 and 5
- Platform fee cannot exceed 20%
- Status transitions are strictly enforced

### Best Practices
- Always check return values
- Verify request status before operations
- Use proper error handling in client applications
- Monitor escrow balances

## Testing

### Unit Tests Example (Clarinet)

```clarity
(define-public (test-create-request)
  (let ((result (contract-call? .fixhive create-service-request
                  "Test Request"
                  "Test Description"
                  "Testing"
                  u1000000)))
    (asserts! (is-ok result) (err u1))
    (ok true)))

(define-public (test-register-provider)
  (let ((result (contract-call? .fixhive register-provider
                  "Test Provider"
                  "Testing Skills")))
    (asserts! (is-ok result) (err u2))
    (ok true)))
```

### Running Tests
```bash
clarinet test
```

### Integration Testing
Test complete workflows:
1. Request creation → Bidding → Assignment → Completion → Payment
2. Request creation → Cancellation → Refund
3. Multiple providers bidding on same request
4. Rating system calculations

## Deployment

### Testnet Deployment

1. Configure your testnet wallet:
```bash
clarinet deployments generate --testnet
```

2. Deploy the contract:
```bash
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Audit the contract thoroughly
2. Test extensively on testnet
3. Configure mainnet deployment:
```bash
clarinet deployments generate --mainnet
```

4. Deploy to mainnet:
```bash
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| `u100` | `err-owner-only` | Operation requires contract owner |
| `u101` | `err-not-found` | Resource not found |
| `u102` | `err-unauthorized` | Caller not authorized |
| `u103` | `err-already-exists` | Resource already exists |
| `u104` | `err-invalid-status` | Invalid status transition |
| `u105` | `err-insufficient-funds` | Insufficient funds in escrow |
| `u106` | `err-invalid-amount` | Invalid amount provided |

## Example Integration

### JavaScript/TypeScript Example

```javascript
import { makeContractCall, broadcastTransaction } from '@stacks/transactions';

async function createServiceRequest(title, description, category, budget) {
  const txOptions = {
    contractAddress: 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7',
    contractName: 'fixhive',
    functionName: 'create-service-request',
    functionArgs: [
      stringAsciiCV(title),
      stringAsciiCV(description),
      stringAsciiCV(category),
      uintCV(budget)
    ],
    network: new StacksTestnet(),
    anchorMode: AnchorMode.Any,
    postConditionMode: PostConditionMode.Allow,
    senderKey: privateKey
  };

  const transaction = await makeContractCall(txOptions);
  const broadcastResponse = await broadcastTransaction(transaction, network);
  return broadcastResponse;
}
```

## Roadmap

### Phase 1 (Current)
- ✅ Core marketplace functionality
- ✅ Escrow system
- ✅ Provider ratings

### Phase 2 (Planned)
- ⏳ Dispute resolution mechanism
- ⏳ Multi-signature approvals
- ⏳ Milestone-based payments
- ⏳ Provider verification badges

### Phase 3 (Future)
- 📋 Advanced search and filtering
- 📋 Reputation staking
- 📋 Insurance pools
- 📋 Cross-chain integration

## Contributing

Contributions are welcome! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## Support

- **Documentation:** [https://docs.fixhive.io](https://docs.fixhive.io)
- **Discord:** [https://discord.gg/fixhive](https://discord.gg/fixhive)
- **Twitter:** [@FixHiveApp](https://twitter.com/FixHiveApp)
- **Email:** support@fixhive.io