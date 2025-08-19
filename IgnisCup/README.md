# 🏁 IgnisCup Racing Championship

**_Ignis = Fire, Flame of Competition_**

A decentralized racing tournament platform built on the Stacks blockchain where drivers compete for glory and STX prize money. Experience the thrill of high-speed racing championships powered by smart contracts.

## 🔥 Overview

IgnisCup is a revolutionary blockchain-based racing championship that brings competitive racing to the decentralized world. Drivers compete in time-limited tournaments by submitting their optimal racing lines, with winners claiming STX rewards from community-funded prize pools.

### Key Features

- **Decentralized Racing Tournaments**: Community-created racing events
- **STX Prize Pools**: Real cryptocurrency rewards for winners
- **Driver Career Tracking**: Comprehensive performance statistics
- **Smart Contract Security**: Transparent and tamper-proof racing logic
- **Championship System**: Track winning streaks and career achievements

## 🏎️ How It Works

### 1. Tournament Creation
Track owners create racing tournaments by:
- Defining a track challenge (racing scenario)
- Setting the optimal racing line solution
- Contributing initial prize money (1 STX registration fee)
- Specifying race duration in blocks

### 2. Driver Registration
Racers join tournaments by:
- Paying the registration fee (1 STX default)
- Submitting their racing line strategy
- Competing against other drivers

### 3. Race Scoring
After the racing period ends:
- Tournament is concluded by any participant
- Driver performances are evaluated against the optimal racing line
- Winners are determined by exact line matching
- Prize pool is distributed to successful drivers

## 📋 Contract Functions

### Public Functions

#### Tournament Management
- `setup-igniscup-tournament`: Create a new racing tournament
- `register-for-race`: Join an active tournament
- `conclude-igniscup-tournament`: End a tournament after duration expires
- `score-igniscup-tournament`: Activate scoring for concluded tournaments

#### Performance & Rewards
- `evaluate-driver-performance`: Check if a driver's line matches optimal solution
- `claim-winnings`: Winners collect their STX rewards

#### Administrative (Race Director Only)
- `set-registration-fee`: Update tournament entry fee
- `emergency-conclude-race`: Force conclude a tournament
- `withdraw-prize-fund`: Manage contract treasury

### Read-Only Functions

#### Tournament Info
- `get-igniscup-tournament`: Get complete tournament data
- `get-race-info`: Get essential race information
- `get-race-champions`: View tournament winners
- `is-race-active`: Check if tournament is currently accepting entries

#### Driver Data
- `get-driver-performance`: View a driver's tournament submission
- `get-driver-career`: Get comprehensive driver statistics
- `can-claim-winnings`: Check if driver has unclaimed rewards

#### General Info
- `get-current-race-id`: Latest completed tournament ID
- `get-next-race-id`: Next tournament ID to be created
- `get-registration-fee`: Current entry fee amount
- `get-prize-fund`: Total STX held in contract

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Hiro Wallet, Xverse, etc.)
- STX for registration fees and gas
- Understanding of racing lines and track optimization

### Deployment
1. Deploy the contract to Stacks blockchain
2. Race Director (contract deployer) can configure parameters
3. Community can start creating tournaments

### Creating Your First Tournament
```clarity
(setup-igniscup-tournament 
  "Monaco Street Circuit: Navigate tight corners with precision braking"
  "brake-early-apex-late-accelerate-smooth"
  u1000) ;; 1000 blocks duration
```

### Joining a Tournament
```clarity
(register-for-race 
  u1 ;; race-id
  "brake-early-apex-late-accelerate-smooth") ;; your racing line guess
```

## 💰 Prize Distribution

- **Entry Fee**: 1 STX (configurable by Race Director)
- **Prize Pool**: Accumulates all registration fees + initial contribution
- **Winner Rewards**: Prize pool divided by number of winners
- **Exact Match Required**: Racing line must perfectly match optimal solution

## 📊 Driver Career System

Track your racing journey with comprehensive statistics:

- **Races Entered**: Total tournaments participated in
- **Races Won**: Number of victories
- **Total Winnings**: Lifetime STX earnings
- **Winning Streak**: Current consecutive wins
- **Championship Streak**: Best winning streak achieved

## 🛡️ Security Features

### Smart Contract Protections
- Race Director access controls
- Tournament state validation
- Double-registration prevention
- Winnings claim verification
- Emergency tournament conclusion
