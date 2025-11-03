# 💰 Split Payments Smart Contract

A Clarity smart contract for automatically splitting STX payments among multiple recipients based on predefined percentages. Perfect for revenue sharing, royalty distribution, and automated payment splitting! 🚀

## ✨ Features

- 🎯 **Percentage-based Distribution**: Set custom percentages for each recipient
- 👥 **Multiple Recipients**: Support for up to 20 recipients per batch
- 💸 **Flexible Payment Methods**: Direct deposits or transfer entire wallet balance
- 🔒 **Owner Controls**: Add, remove, and update recipients (owner only)
- ⚡ **Batch Operations**: Distribute to multiple recipients in one transaction
- 🛡️ **Safety Features**: Emergency withdraw and contract pause functionality
- 📊 **Comprehensive Tracking**: Monitor total received and distributed amounts

## 🚀 Quick Start

### Deploy the Contract

```bash
clarinet deploy
```

### Basic Usage

1. **Add Recipients** (Owner only):
```clarity
(contract-call? .finance-payments add-recipient 'SP1ABC...DEF u25) ;; 25%
(contract-call? .finance-payments add-recipient 'SP2GHI...JKL u75) ;; 75%
```

2. **Deposit Funds**:
```clarity
(contract-call? .finance-payments deposit u1000000) ;; 1 STX
```

3. **Distribute to All**:
```clarity
(contract-call? .finance-payments distribute-all)
```

## 📋 Contract Functions

### 👑 Owner Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `add-recipient` | Add new payment recipient | `recipient: principal, percentage: uint` |
| `remove-recipient` | Remove existing recipient | `recipient: principal` |
| `update-recipient-percentage` | Update recipient's percentage | `recipient: principal, new-percentage: uint` |
| `emergency-withdraw` | Withdraw all funds to owner | None |
| `pause-contract` | Pause all contract operations | None |
| `resume-contract` | Resume contract operations | None |

### 💳 Payment Functions

| Function | Description | Parameters |
|----------|-------------|------------|
| `deposit` | Deposit specific amount | `amount: uint` |
| `receive-payment` | Transfer entire wallet balance | None |
| `distribute-all` | Distribute entire contract balance | None |
| `distribute-amount` | Distribute specific amount | `amount: uint` |
| `distribute-to-recipient` | Pay specific recipient their share | `recipient: principal` |
| `batch-distribute` | Distribute to multiple recipients | `recipients-list: (list 20 principal)` |

### 📊 Read-Only Functions

| Function | Description | Returns |
|----------|-------------|---------|
| `get-contract-info` | Get complete contract status | Contract details object |
| `get-recipient-percentage` | Get recipient's percentage | `uint` |
| `get-contract-balance` | Get current contract balance | `uint` |
| `is-recipient` | Check if address is recipient | `bool` |
| `calculate-share` | Calculate share for amount/percentage | `uint` |

## 💡 Usage Examples

### Setting Up Revenue Sharing

````clarity
;; Add team members with their revenue shares
(contract-call? .finance-payments add-recipient 'SP1FOUNDER u40)    ;; Founder: 40%
(contract-call? .finance-payments add-recipient 'SP2DEVELOPER u30)  ;; Developer: 30%
(contract-call? .finance-payments add-recipient 'SP3MARKETING u20)  ;; Marketing: 20%
(contract-call?

