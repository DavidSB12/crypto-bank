# 🏦 CryptoBank

A decentralized Ethereum bank smart contract built with Solidity, featuring deposits, withdrawals, and an interest accrual system. Developed as a learning project to practice core Solidity patterns and best practices.

![Solidity](https://img.shields.io/badge/Solidity-0.8.24-363636?style=for-the-badge&logo=solidity)
![License](https://img.shields.io/badge/License-LGPL--3.0-blue?style=for-the-badge)
![OpenZeppelin](https://img.shields.io/badge/OpenZeppelin-ReentrancyGuard-4E5EE4?style=for-the-badge)

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Contract Architecture](#contract-architecture)
- [Security](#security)
- [Getting Started](#getting-started)
- [Function Reference](#function-reference)
- [Interest Calculation](#interest-calculation)
- [Events](#events)
- [Custom Errors](#custom-errors)

---

## Overview

CryptoBank is a multi-user Ethereum savings bank deployed on-chain. Users can deposit ETH, withdraw their funds, and claim interest accrued over time based on their deposit duration. The contract is managed by an admin who can configure limits and fund the interest pool.

---

## Features

| Feature | Description |
|---|---|
| 💰 Multi-user deposits | Each user has an isolated balance |
| 🏧 Withdrawals | Users can withdraw any amount up to their balance |
| 📈 Interest accrual | Time-based interest calculated in basis points |
| 📜 Transaction history | Full on-chain history per user with transaction types |
| 🔐 Admin controls | Configurable max balance, min deposit, and interest rate |
| 🏦 Contract funding | Admin can fund the interest pool |

---

## Contract Architecture

```
CryptoBank
├── Enums
│   └── TransactionType       { DEPOSIT, WITHDRAWAL, INTEREST }
├── Structs
│   └── Transaction           { amount, timestamp, transactionType }
├── State Variables
│   ├── maxBalance            Maximum ETH balance per user
│   ├── minDeposit            Minimum ETH per deposit
│   ├── interestRateBps       Annual interest rate in basis points
│   ├── admin                 Contract administrator address
│   ├── userBalance           mapping(address => uint256)
│   ├── userHistory           mapping(address => Transaction[])
│   └── lastDepositTimestamp  mapping(address => uint256)
├── User Functions
│   ├── depositEther()
│   ├── withdrawEther(amount)
│   ├── claimInterest()
│   ├── getMyBalance()
│   ├── getMyHistory()
│   └── calculateInterests(address)
└── Admin Functions
    ├── modifyMaxBalance(newMax)
    ├── modifyMinDeposit(newMin)
    ├── modifyInterestRate(newRate)
    └── fundContract()
```

---

## Security

This contract implements several security best practices:

- **CEI Pattern (Checks-Effects-Interactions)**: All state updates happen before any external calls, preventing reentrancy exploits.
- **ReentrancyGuard**: OpenZeppelin's `nonReentrant` modifier is applied to `withdrawEther` and `claimInterest` as a defense-in-depth layer.
- **Custom Errors**: Gas-efficient custom errors instead of `require` strings.
- **Admin isolation**: Admin operations are restricted via the `checkAdmin` modifier.

> ⚠️ This contract has not been professionally audited. Do not use in production without a full security audit.

---

## Getting Started

### Prerequisites

- [Remix IDE](https://remix.ethereum.org) or a local Hardhat/Foundry setup
- OpenZeppelin Contracts (`@openzeppelin/contracts`)

### Deploy

Pass the following parameters to the constructor:

| Parameter | Type | Description | Example |
|---|---|---|---|
| `maxBalance_` | `uint256` | Max ETH per user (in wei) | `5000000000000000000` (5 ETH) |
| `minDeposit_` | `uint256` | Min deposit amount (in wei) | `100000000000000000` (0.1 ETH) |
| `admin_` | `address` | Admin wallet address | `0xYourAddress` |
| `interestRateBps_` | `uint256` | Annual rate in basis points | `500` (5%) |

### Fund the contract

After deployment, the admin must fund the contract to enable interest payments:

```solidity
fundContract{ value: 10 ether }()
```

---

## Function Reference

### User Functions

#### `depositEther()`
Deposits ETH into the user's account.
- **Payable**: send ETH with the call
- **Reverts if**: `msg.value < minDeposit` or balance would exceed `maxBalance`

#### `withdrawEther(uint256 amount_)`
Withdraws ETH from the user's account.
- **Reverts if**: `amount_` exceeds user's balance

#### `claimInterest()`
Claims all accrued interest since the last deposit or claim.
- **Reverts if**: calculated interest equals 0

#### `getMyBalance() → uint256`
Returns the caller's current ETH balance in wei.

#### `getMyHistory() → Transaction[]`
Returns the full transaction history of the caller.

#### `calculateInterests(address user_) → uint256`
Returns the pending interest in wei for a given address.

### Admin Functions

| Function | Description |
|---|---|
| `modifyMaxBalance(uint256)` | Update the per-user maximum balance |
| `modifyMinDeposit(uint256)` | Update the minimum deposit amount |
| `modifyInterestRate(uint256)` | Update the annual interest rate in BPS |
| `fundContract()` | Send ETH to the contract to fund interest payments |

---

## Interest Calculation

Interest is calculated using simple interest with basis points to avoid floating point arithmetic:

```
interest = (balance × interestRateBps × timeElapsed) / (10_000 × 365 days)
```

Where:
- `interestRateBps`: e.g. `500` = 5% annual rate
- `timeElapsed`: seconds since last deposit or interest claim
- `365 days`: `31_536_000` seconds (Solidity time unit)
- `10_000`: basis point denominator

**Example**: 1 ETH deposited for 30 days at 5% APR:
```
(1e18 × 500 × 2_592_000) / (10_000 × 31_536_000) ≈ 4_109_589_041_095 wei ≈ 0.0041 ETH
```

---

## Events

| Event | Parameters | Emitted when |
|---|---|---|
| `EtherDeposit` | `address indexed user_`, `uint256 etherAmount_` | User deposits ETH |
| `EtherWithdraw` | `address indexed user_`, `uint256 etherAmount_` | User withdraws ETH |
| `InterestClaimed` | `address indexed user_`, `uint256 interest_` | User claims interest |

---

## Custom Errors

| Error | Thrown when |
|---|---|
| `CryptoBank__NotAdmin` | Caller is not the admin |
| `CryptoBank__MaxBalanceReached` | Deposit would exceed `maxBalance` |
| `CryptoBank__InsufficientBalance` | Withdrawal exceeds user balance |
| `CryptoBank__TransferFailed` | ETH transfer via `call` failed |
| `CryptoBank__MinDepositRequired` | Deposit below `minDeposit` |
| `CryptoBank__NoInterestAccrued` | Calculated interest is 0 |

---

## License

Distributed under the [LGPL-3.0-only](LICENSE) license.
