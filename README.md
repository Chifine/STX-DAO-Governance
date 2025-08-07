# STX DAO Governance System

This repository contains a Clarity smart contract implementing a decentralized governance system for an STX-based DAO. It enables token minting, proposal creation, voting, delegation, and execution of proposals.

## Table of Contents

* [Overview](#overview)
* [Features](#features)
* [Getting Started](#getting-started)

  * [Prerequisites](#prerequisites)
  * [Deployment](#deployment)
* [Contract Interfaces](#contract-interfaces)

  * [Public Functions](#public-functions)

    * [`mint-tokens`](#mint-tokens)
    * [`create-proposal`](#create-proposal)
    * [`vote`](#vote)
    * [`execute-proposal`](#execute-proposal)
    * [`delegate-votes`](#delegate-votes)
    * [`undelegate-votes`](#undelegate-votes)
    * [Admin Updaters](#admin-updaters)

      * [`update-min-proposal-threshold`](#update-min-proposal-threshold)
      * [`update-voting-duration`](#update-voting-duration)
      * [`update-quorum-percentage`](#update-quorum-percentage)
  * [Read-Only Functions](#read-only-functions)
* [Governance Parameters](#governance-parameters)
* [Error Codes](#error-codes)

## Overview

The STX DAO Governance System contract provides core governance primitives:

* Minting and tracking of governance tokens
* Proposal lifecycle: creation, voting, execution
* Vote delegation (simplified)
* Adjustable governance parameters by contract owner

It uses block heights to manage voting periods and enforces quorum and majority rules.

## Features

* **Mint Tokens**: Only the contract owner can mint governance tokens.
* **Proposal Creation**: Token holders with a minimum balance can create proposals.
* **Voting**: Supports for/against voting within a preset block range.
* **Execution**: Proposals can be executed after voting ends if quorum and majority are met.
* **Delegation**: Simple delegation of voting power to another principal.
* **Governance Parameters**: Owner can update thresholds, durations, and quorum.

## Getting Started

### Prerequisites

* A Clarity-compatible network (e.g., Stacks blockchain).
* A local Clarity compiler and development environment.
* A funded contract owner account (for deployment and administration).

### Deployment

1. Compile the contract using the Clarity compiler.
2. Deploy to your target network with your contract owner account.
3. Record the deployed contract address for interacting.

## Contract Interfaces

### Public Functions

#### `mint-tokens`

````clarity
(define-public (mint-tokens (recipient principal) (amount uint)) ...)```

- **Description**: Mints a specified amount of governance tokens to the `recipient`.
- **Access**: Only `CONTRACT_OWNER`.
- **Returns**: `ok amount` on success.

#### `create-proposal`

```clarity
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500))) ...)```

- **Description**: Creates a new proposal with title and description.
- **Requirements**:
  - Proposer must hold at least `min-proposal-threshold` tokens.
- **Voting Period**:
  - Starts after 1 day delay (in blocks).
  - Duration set by `voting-duration` variable.
- **Returns**: `ok proposal-id` on success.

#### `vote`

```clarity
(define-public (vote (proposal-id uint) (support bool)) ...)```

- **Description**: Casts a vote (for or against) on a proposal.
- **Requirements**:
  - Voting period must be active (between `start-block` and `end-block`).
  - Voter must not have voted already.
  - Voter must hold at least 1 token.
- **Returns**: `ok weight` (voting power used).

#### `execute-proposal`

```clarity
(define-public (execute-proposal (proposal-id uint)) ...)```

- **Description**: Marks a passed proposal as executed and performs its logic.
- **Requirements**:
  - Voting period must have ended.
  - Not already executed.
  - Total votes ≥ quorum.
  - Votes for > votes against.
- **Returns**: `ok true` on execution.

#### `delegate-votes`

```clarity
(define-public (delegate-votes (delegate principal)) ...)```

- **Description**: Delegates the caller’s voting power to another principal.
- **Returns**: `ok delegate`.

#### `undelegate-votes`

```clarity
(define-public (undelegate-votes) ...)```

- **Description**: Removes any existing vote delegation.
- **Returns**: `ok true`.

#### Admin Updaters

##### `update-min-proposal-threshold`

```clarity
(define-public (update-min-proposal-threshold (new-threshold uint)) ...)```

- **Access**: Only `CONTRACT_OWNER`.
- **Description**: Updates the minimum token threshold required to create proposals.
- **Returns**: `ok new-threshold`.

##### `update-voting-duration`

```clarity
(define-public (update-voting-duration (new-duration uint)) ...)```

- **Access**: Only `CONTRACT_OWNER`.
- **Description**: Updates the voting period length (in blocks).
- **Returns**: `ok new-duration`.

##### `update-quorum-percentage`

```clarity
(define-public (update-quorum-percentage (new-quorum uint)) ...)```

- **Access**: Only `CONTRACT_OWNER`.
- **Description**: Updates quorum requirement in basis points (max 5000).
- **Returns**: `ok new-quorum`.

### Read-Only Functions

- `get-proposal (proposal-id)`: Returns full proposal details.
- `get-vote (proposal-id, voter)`: Returns the voter’s recorded vote.
- `get-token-balance (user)`: Returns a user’s token balance.
- `get-delegate (user)`: Returns a user’s delegate principal.
- `get-governance-params`: Returns current governance parameters.
- `get-proposal-status (proposal-id)`: Returns status (`pending`, `active`, `passed`, `failed`, `executed`) and participation rate.

## Governance Parameters

- **`min-proposal-threshold`**: Minimum tokens to propose (default 1,000,000).
- **`voting-duration`**: Number of blocks for voting (default 1,440).
- **`quorum-percentage`**: Quorum as basis points (default 2,000 = 20%).
- **`total-supply`**: Total supply of governance tokens (default 100,000,000).

## Error Codes

| Code                  | Description                                  |
|-----------------------|----------------------------------------------|
| `u400` (`ERR_UNAUTHORIZED`)         | Caller is not authorized.                   |
| `u401` (`ERR_PROPOSAL_NOT_FOUND`)   | Specified proposal does not exist.          |
| `u402` (`ERR_ALREADY_VOTED`)        | Voter has already cast a vote.              |
| `u403` (`ERR_VOTING_ENDED`)         | Voting period not active.                   |
| `u404` (`ERR_INSUFFICIENT_TOKENS`)  | Not enough tokens for action.               |
| `u405` (`ERR_PROPOSAL_ACTIVE`)      | Proposal still active or already executed.  |
| `u406` (`ERR_INVALID_DURATION`)     | Voting duration or quorum value invalid.    |

---

For questions or contributions, please open an issue or submit a pull request.  

````
