# EventDAO

A decentralized smart contract for collaborative event coordination with preference aggregation on the Stacks blockchain. EventDAO enables groups to democratically decide on event details such as dates, venues, and other options through a transparent voting mechanism.

## Overview

EventDAO provides a trustless platform for organizing events where participants can vote on different options (dates, venues, formats, etc.) and collectively determine the best choice. The smart contract ensures transparency, prevents double voting, and allows participants to change their preferences until the event creator finalizes the decision.

## Features

- **Event Creation**: Anyone can create events with titles and descriptions
- **Option Management**: Event creators can add multiple options (e.g., different dates or venues) for participants to vote on
- **Participant Registration**: Users must join an event before voting, ensuring accountability
- **Democratic Voting**: One vote per participant with the ability to change votes before the event closes
- **Vote Tracking**: Real-time vote counts for each option with transparent aggregation
- **Event Lifecycle Management**: Creators can close events to finalize decisions
- **On-chain Transparency**: All events, options, and votes are permanently recorded on the blockchain

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Contract Version**: 1.0.0
- **Network**: Compatible with Stacks mainnet and testnet

### Data Structures

The contract uses the following primary data maps:

- `events`: Stores event metadata (creator, title, description, status, participant count)
- `event-options`: Contains option details and vote counts for each choice
- `event-option-ids`: Maps event IDs and indices to option IDs for enumeration
- `event-option-count`: Tracks the total number of options per event
- `participant-votes`: Records each participant's vote and timestamp
- `event-participants`: Maintains the list of registered participants per event

### Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Event or option not found
- `u102`: Participant already exists (duplicate join attempt)
- `u103`: Unauthorized operation
- `u104`: Event is closed, no modifications allowed
- `u105`: Invalid option for the specified event
- `u106`: Participant has already voted
- `u107`: Event is not closed (for operations requiring closed events)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) v18+ (for testing)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/) package manager

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd EventDAO
```

2. Install dependencies:
```bash
cd EventDAO_contract
npm install
```

3. Verify installation:
```bash
clarinet --version
```

### Running Tests

Execute the test suite:
```bash
npm test
```

Run tests with coverage and cost analysis:
```bash
npm run test:report
```

Watch mode for continuous testing:
```bash
npm run test:watch
```

## Usage Examples

### Creating an Event

```clarity
(contract-call? .EventDAO create-event
    "Team Offsite 2024"
    u"Annual team building event - voting on best dates and location")
;; Returns: (ok u1) where u1 is the event-id
```

### Adding Options to an Event

```clarity
;; Add date option
(contract-call? .EventDAO add-event-option
    u1
    "March 15-17, 2024"
    u"Weekend retreat at mountain lodge")
;; Returns: (ok u1) where u1 is the option-id

;; Add alternative date option
(contract-call? .EventDAO add-event-option
    u1
    "April 5-7, 2024"
    u"Weekend retreat at beach resort")
;; Returns: (ok u2)
```

### Joining an Event

```clarity
(contract-call? .EventDAO join-event u1)
;; Returns: (ok true)
```

### Voting for an Option

```clarity
(contract-call? .EventDAO vote-for-option u1 u2)
;; Votes for option u2 in event u1
;; Returns: (ok true)
```

### Changing Your Vote

```clarity
(contract-call? .EventDAO change-vote u1 u1)
;; Changes vote from previous option to option u1 in event u1
;; Returns: (ok true)
```

### Closing an Event

```clarity
(contract-call? .EventDAO close-event u1)
;; Only the event creator can close the event
;; Returns: (ok true)
```

### Reading Event Data

```clarity
;; Get event details
(contract-call? .EventDAO get-event u1)

;; Get option details
(contract-call? .EventDAO get-option u1)

;; Get option by index
(contract-call? .EventDAO get-event-option-by-index u1 u0)

;; Get option count for an event
(contract-call? .EventDAO get-event-option-count u1)

;; Check participant's vote
(contract-call? .EventDAO get-participant-vote u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)

;; Verify if participant has joined
(contract-call? .EventDAO has-joined-event u1 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `create-event`
Creates a new event with a title and description.

**Parameters:**
- `title` (string-ascii 100): Event title
- `description` (string-utf8 500): Event description

**Returns:** `(ok uint)` - The event ID

**Authorization:** Any user

---

#### `add-event-option`
Adds a voting option to an existing event.

**Parameters:**
- `event-id` (uint): The ID of the event
- `option-name` (string-ascii 100): Name of the option
- `option-details` (string-utf8 200): Detailed description of the option

**Returns:** `(ok uint)` - The option ID

**Authorization:** Event creator only

**Requirements:**
- Event must be open
- Caller must be the event creator

---

#### `join-event`
Registers a participant for an event.

**Parameters:**
- `event-id` (uint): The ID of the event to join

**Returns:** `(ok bool)`

**Authorization:** Any user

**Requirements:**
- Event must be open
- User must not have already joined

---

#### `vote-for-option`
Casts a vote for a specific option.

**Parameters:**
- `event-id` (uint): The ID of the event
- `option-id` (uint): The ID of the option to vote for

**Returns:** `(ok bool)`

**Authorization:** Event participants only

**Requirements:**
- Event must be open
- Caller must have joined the event
- Option must belong to the specified event
- Caller must not have already voted

---

#### `change-vote`
Changes an existing vote to a different option.

**Parameters:**
- `event-id` (uint): The ID of the event
- `new-option-id` (uint): The ID of the new option to vote for

**Returns:** `(ok bool)`

**Authorization:** Event participants who have already voted

**Requirements:**
- Event must be open
- Caller must have previously voted
- New option must belong to the specified event

---

#### `close-event`
Closes an event, preventing further votes or modifications.

**Parameters:**
- `event-id` (uint): The ID of the event to close

**Returns:** `(ok bool)`

**Authorization:** Event creator only

**Requirements:**
- Event must be open
- Caller must be the event creator

---

### Read-Only Functions

#### `get-event`
Retrieves event details.

**Parameters:**
- `event-id` (uint): The ID of the event

**Returns:** Event data or none

---

#### `get-option`
Retrieves option details including vote count.

**Parameters:**
- `option-id` (uint): The ID of the option

**Returns:** Option data or none

---

#### `get-event-option-by-index`
Retrieves an option by its index within an event.

**Parameters:**
- `event-id` (uint): The ID of the event
- `index` (uint): The index of the option (0-based)

**Returns:** Option data or none

---

#### `get-event-option-count`
Gets the total number of options for an event.

**Parameters:**
- `event-id` (uint): The ID of the event

**Returns:** `{count: uint}`

---

#### `get-participant-vote`
Retrieves a participant's vote for an event.

**Parameters:**
- `event-id` (uint): The ID of the event
- `participant` (principal): The participant's address

**Returns:** Vote data or none

---

#### `has-joined-event`
Checks if a participant has joined an event.

**Parameters:**
- `event-id` (uint): The ID of the event
- `participant` (principal): The participant's address

**Returns:** `(ok bool)`

---

#### `get-event-nonce`
Gets the current event counter.

**Returns:** `(ok uint)` - Current event nonce

---

#### `get-option-nonce`
Gets the current option counter.

**Returns:** `(ok uint)` - Current option nonce

---

## Deployment Guide

### Local Deployment (Testnet)

1. Configure Clarinet settings in `Clarinet.toml`

2. Check contract syntax:
```bash
clarinet check
```

3. Test in Clarinet console:
```bash
clarinet console
```

4. Deploy to local devnet:
```bash
clarinet integrate
```

### Testnet Deployment

1. Configure your testnet wallet in `settings/Testnet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure mainnet settings in `settings/Mainnet.toml`

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on [Stacks Explorer](https://explorer.stacks.co/)

## Security Considerations

### Access Control
- Only event creators can add options and close events
- Only registered participants can vote
- Vote changes are restricted to the original voter

### Vote Integrity
- One vote per participant per event enforced through data maps
- Double voting prevented by checking existing votes before recording
- Vote counts are automatically maintained and cannot be manipulated

### Event Lifecycle
- Events must be open for voting and modifications
- Once closed, events cannot be reopened (immutable decisions)
- Option validity is checked against event ownership

### Data Validation
- All string inputs have maximum length constraints to prevent bloat
- Event and option existence validated before operations
- Cross-event option voting prevented through validation checks

### Known Limitations
- Winner determination must be performed off-chain by iterating through options
- No built-in quorum requirements (can be added in future versions)
- Event creators have unilateral closing power (consider multi-sig for critical events)
- No time-based automatic closure mechanism

### Best Practices
- Verify event details before joining and voting
- Event creators should communicate closing timeline to participants
- Use descriptive option names and details for clarity
- Consider off-chain coordination for large-scale events

## Architecture

### Workflow

1. **Event Creation**: A user creates an event with a title and description
2. **Option Addition**: The creator adds multiple options for participants to choose from
3. **Participant Registration**: Users join the event to become eligible voters
4. **Voting Period**: Participants vote for their preferred option (can change votes)
5. **Event Closure**: The creator closes the event to finalize voting
6. **Result Analysis**: Off-chain analysis determines the winning option by comparing vote counts

### State Management

The contract uses data variables for auto-incrementing IDs:
- `event-nonce`: Tracks the next event ID
- `option-nonce`: Tracks the next option ID

Maps are used for efficient storage and retrieval of:
- Event metadata and status
- Option details and vote counts
- Participant registration and voting records

## Development

### Project Structure

```
EventDAO/
├── EventDAO_contract/
│   ├── contracts/
│   │   └── EventDAO.clar          # Main smart contract
│   ├── tests/                      # Test files
│   ├── settings/                   # Network configurations
│   ├── package.json                # Node dependencies
│   └── tsconfig.json               # TypeScript configuration
└── README.md                       # This file
```

### Contributing

Contributions are welcome. Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

ISC License

## Support

For questions, issues, or feature requests, please open an issue in the repository.

## Roadmap

Potential future enhancements:
- Multi-signature event management
- Time-based automatic event closure
- Quorum requirements for valid decisions
- Weighted voting mechanisms
- Event templates for common use cases
- Integration with calendar systems
- Token-gated event access
