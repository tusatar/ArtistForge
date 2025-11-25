# ArtistForge

A decentralized creative commission marketplace built on the Stacks blockchain that connects artists with clients for custom creative work.

## Overview

ArtistForge enables clients to post commission requests and artists to pitch their services in a trustless environment. The smart contract holds funds in escrow and manages the entire commission lifecycle from posting to delivery and payment.

## Features

- **Escrow System**: Funds are held securely in the smart contract until work is delivered
- **Artist Portfolios**: Artists can register and build their on-chain reputation
- **Pitch System**: Multiple artists can submit proposals for each commission
- **Reputation Tracking**: Automatic reputation calculation based on completed work
- **Platform Fee**: Configurable marketplace cut (default 7%, max 20%)
- **Commission Lifecycle Management**: Full workflow from posting to completion

## Commission Status Flow

```
1. POSTED (u1) → Client creates commission, funds held in escrow
2. CLAIMED (u2) → Client awards commission to chosen artist
3. CREATING (u3) → Artist begins work
4. DELIVERED (u4) → Artist submits completed work
5. VOIDED (u5) → Client cancels unclaimed commission (refund issued)
6. CONTESTED (u6) → Reserved for future dispute resolution
```

## Core Functions

### For Clients

#### `post-commission`
Create a new commission request with funds held in escrow.

**Parameters:**
- `project-name` (string-ascii 100): Name of the project
- `brief` (string-ascii 500): Detailed description of requirements
- `art-type` (string-ascii 50): Type of art (e.g., "digital illustration", "logo design")
- `offer` (uint): Payment amount in microSTX

**Returns:** Commission ID

**Example:**
```clarity
(contract-call? .artistforge post-commission 
  "Fantasy Character Design" 
  "Need a detailed character illustration for my game..." 
  "Digital Illustration" 
  u1000000)
```

#### `award-commission`
Select an artist from submitted pitches to work on the commission.

**Parameters:**
- `commission-id` (uint): ID of the commission
- `artist` (principal): Address of the chosen artist

#### `release-funds`
Release payment to artist after delivery is approved.

**Parameters:**
- `commission-id` (uint): ID of the completed commission

**Note:** Platform fee (default 7%) is automatically deducted and sent to contract owner.

#### `void-commission`
Cancel a commission that hasn't been claimed yet and receive a full refund.

**Parameters:**
- `commission-id` (uint): ID of the commission to cancel

#### `review-artist`
Leave a reputation score for an artist (1-5 scale).

**Parameters:**
- `artist` (principal): Artist's address
- `reputation` (uint): Score from 1 to 5

### For Artists

#### `register-artist`
Create an artist portfolio to start receiving commission opportunities.

**Parameters:**
- `artist-name` (string-ascii 50): Display name
- `specialties` (string-ascii 200): Description of skills and specialties

**Example:**
```clarity
(contract-call? .artistforge register-artist 
  "CryptoArtist" 
  "Digital illustrations, character design, NFT art")
```

#### `submit-pitch`
Submit a proposal for an open commission.

**Parameters:**
- `commission-id` (uint): ID of the commission
- `quote` (uint): Your price quote in microSTX
- `pitch-note` (string-ascii 300): Explanation of your approach

#### `begin-creation`
Mark that you've started work on an awarded commission.

**Parameters:**
- `commission-id` (uint): ID of the commission

#### `deliver-artwork`
Submit completed artwork for client approval.

**Parameters:**
- `commission-id` (uint): ID of the commission

## Read-Only Functions

### `get-creative-commission`
Retrieve details of a specific commission.

**Parameters:**
- `commission-id` (uint)

**Returns:** Commission details including client, artist, status, offer amount, etc.

### `get-artist-portfolio`
View an artist's portfolio information.

**Parameters:**
- `artist` (principal)

**Returns:** Artist profile with name, specialties, reputation, and work count.

### `get-pitch`
View a specific pitch submitted for a commission.

**Parameters:**
- `commission-id` (uint)
- `artist` (principal)

### `get-held-funds`
Check the amount held in escrow for a commission.

**Parameters:**
- `commission-id` (uint)

### `get-marketplace-cut`
View the current platform fee percentage.

### `get-commission-counter`
Get the total number of commissions created.

## Data Structures

### Creative Commission
```clarity
{
  client: principal,
  artist: (optional principal),
  project-name: (string-ascii 100),
  brief: (string-ascii 500),
  art-type: (string-ascii 50),
  offer: uint,
  status: uint,
  listed-at: uint,
  delivered-at: (optional uint)
}
```

### Artist Portfolio
```clarity
{
  artist-name: (string-ascii 50),
  specialties: (string-ascii 200),
  reputation: uint,
  finished-works: uint,
  accepting-work: bool
}
```

### Commission Pitch
```clarity
{
  quote: uint,
  pitch-note: (string-ascii 300),
  pitched-at: uint
}
```

## Security Features

- **Escrow Protection**: Funds are locked in contract until delivery is confirmed
- **Authorization Checks**: Only authorized parties can perform specific actions
- **Status Validation**: Prevents invalid state transitions
- **Owner Controls**: Admin functions restricted to contract owner

## Error Codes

- `u100` - Owner only operation
- `u101` - Commission/Portfolio not found
- `u102` - Unauthorized action
- `u103` - Already exists
- `u104` - Invalid status for this operation
- `u105` - Insufficient funds
- `u106` - Invalid amount

## Typical Workflow

1. **Client posts commission** → Funds locked in escrow
2. **Artists submit pitches** → Multiple proposals with quotes
3. **Client awards commission** → Chosen artist assigned
4. **Artist begins work** → Status updated to creating
5. **Artist delivers** → Work submitted for review
6. **Client releases payment** → Funds distributed (93% artist, 7% platform)
7. **Client reviews artist** → Reputation updated

## Admin Functions

### `set-marketplace-cut`
Update the platform fee percentage (owner only).

**Parameters:**
- `new-cut` (uint): New percentage (max 20)

## Future Enhancements

The contract includes a `CONTESTED` status for potential dispute resolution features, which could include:
- Arbitration system
- Milestone-based payments
- Revision requests
- Mediation process