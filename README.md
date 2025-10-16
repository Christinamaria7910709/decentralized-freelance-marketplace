# Decentralized Freelance Marketplace

A peer-to-peer freelancing platform built on Stacks blockchain that enables direct client-freelancer interactions without intermediaries. The platform uses smart contracts to manage project agreements, milestone-based payments, and reputation tracking.

## Core Features

### Escrow and Milestone Management
- Secure fund escrow system
- Automated milestone-based payments
- Project cancellation and refund handling
- Multi-phase project workflow support

### Reputation System
- On-chain reputation tracking
- Verified project completion records
- Client ratings and feedback
- Skill verification mechanism
- Trust score calculation

## Smart Contracts

### 1. Escrow-Milestone Manager (`escrow-milestone-manager`)
Handles the financial aspects and project workflow:
- Escrow creation and management
- Milestone-based payment releases
- Project cancellation and dispute handling
- Fund locking and release mechanisms

### 2. Reputation Verification System (`reputation-verification-system`)
Manages freelancer and client reputations:
- Project completion records
- Rating submission and verification
- Trust score calculations
- Skill endorsement tracking

## Getting Started

```bash
# Install dependencies
npm install

# Run tests
npm test

# Check contract syntax
clarinet check
```