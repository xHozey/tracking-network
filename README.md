# Postal Services - Hyperledger Fabric Parcel Tracking Network

A blockchain-based postal parcel tracking system built on Hyperledger Fabric. This network enables secure, transparent tracking of parcels across multiple cities and organizations.

## 🌐 Network Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                         PostalServices Channel                           │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│   ┌─────────────────────────────┐    ┌─────────────────────────────┐   │
│   │         Org1 (MSP)          │    │         Org2 (MSP)          │   │
│   │                             │    │                             │   │
│   │  ┌─────────┐  ┌─────────┐  │    │      ┌─────────────┐        │   │
│   │  │ Nairobi │  │ Atlanta │  │    │      │  Singapore  │        │   │
│   │  │ (peer0) │  │ (peer1) │  │    │      │   (peer0)   │        │   │
│   │  │  :7051  │  │  :8051  │  │    │      │    :9051    │        │   │
│   │  └─────────┘  └─────────┘  │    │      └─────────────┘        │   │
│   │                             │    │                             │   │
│   │     CA: ca.org1 (:7054)    │    │    CA: ca.org2 (:8054)     │   │
│   └─────────────────────────────┘    └─────────────────────────────┘   │
│                                                                          │
│                    ┌──────────────────────┐                             │
│                    │   Orderer Node       │                             │
│                    │     (Raft)           │                             │
│                    │      :7050           │                             │
│                    └──────────────────────┘                             │
└─────────────────────────────────────────────────────────────────────────┘
```

## 📋 Features

### Network Components
- **Channel**: PostalServices - dedicated channel for postal tracking
- **Organizations**: 
  - Org1: Nairobi and Atlanta peers
  - Org2: Singapore peer
- **Ordering Service**: Raft consensus
- **Certificate Authorities**: 2 CAs (one per organization)

### Chaincode Features
- **Assets**: 
  - `Parcel`: destination, currentAddress, status (Good/Damaged/Destroyed)
  - `User`: postal employees with roles and locations

- **Transactions**:
  - `createUser`: Register postal employees
  - `createParcel`: Create new parcels
  - `transport`: Move parcel to new address
  - `changeStatus`: Update parcel condition (one-way: Good → Damaged → Destroyed)

- **Events**:
  - `Distribution`: Emitted when parcel reaches final destination

### Status Transition Rules
```
Good ──────► Damaged ──────► Destroyed
  │            │               │
  │            │               │
  ▼            ▼               ▼
  ✗ Cannot go backwards       Final state
```

## 🚀 Prerequisites

- Docker & Docker Compose (v2.0+)
- Node.js (v16+)
- Hyperledger Fabric binaries (v2.5)

### Install Fabric Binaries
```bash
curl -sSL https://bit.ly/2ysbOFE | bash -s -- 2.5.0 1.5.5 -d -s
export PATH=$PATH:$(pwd)/bin
```

## 📦 Project Structure

```
tracking-network/
├── network/                    # Fabric network configuration
│   ├── docker-compose.yaml     # Container definitions
│   ├── configtx.yaml          # Channel configuration
│   ├── crypto-config.yaml     # Crypto material config
│   ├── network.sh             # Main network script
│   └── scripts/               # Deployment scripts
│       ├── register-enroll.sh
│       ├── create-channel.sh
│       ├── deploy-chaincode.sh
│       └── envVar.sh
├── chaincode/                  # Smart contracts
│   └── parcel/
│       ├── package.json
│       ├── index.js
│       └── lib/
│           └── parcelContract.js
├── cli/                        # Command line interface
│   ├── package.json
│   ├── index.js
│   └── lib/
│       ├── network.js
│       ├── userOperations.js
│       └── parcelOperations.js
└── README.md
```

## 🔧 Deployment

### 1. Start the Network

```bash
cd network

# Make scripts executable
chmod +x network.sh
chmod +x scripts/*.sh

# Start the network (this will take a few minutes)
./network.sh up
```

This command will:
1. Start Certificate Authorities
2. Generate crypto materials
3. Create genesis block
4. Start orderer and peer nodes
5. Create PostalServices channel
6. Join all peers to channel
7. Deploy parcel chaincode

### 2. Verify Network Status

```bash
./network.sh status
```

### 3. Stop the Network

```bash
./network.sh down
```

## 💻 CLI Usage

### Setup CLI
```bash
cd cli
npm install
```

### Available Commands

#### Create a User
```bash
# Interactive mode
node index.js create-user

# With options
node index.js create-user -i USER001 -n "John Doe" -r employee -l Nairobi
```

#### Create a Parcel
```bash
# Interactive mode
node index.js create-parcel

# With options
node index.js create-parcel -i PARCEL001 -d "Atlanta" -a "Nairobi Sorting Center" -u USER001
```

#### Transport a Parcel
```bash
# Interactive mode
node index.js transport

# With options
node index.js transport -i PARCEL001 -a "Singapore Hub" -u USER001
```

#### Change Parcel Status
```bash
# Interactive mode
node index.js change-status

# With options
node index.js change-status -i PARCEL001 -s Damaged -u USER001 -r "Package was dropped"
```

#### List Parcels
```bash
node index.js list-parcels
```

#### List Users
```bash
node index.js list-users
```

#### Get Parcel Details
```bash
node index.js get-parcel PARCEL001
```

#### Get Parcel History
```bash
node index.js history PARCEL001
```

## 📝 Example Workflow

```bash
# 1. Create postal employees
node index.js create-user -i EMP001 -n "Alice" -r employee -l Nairobi
node index.js create-user -i EMP002 -n "Bob" -r employee -l Atlanta
node index.js create-user -i EMP003 -n "Charlie" -r employee -l Singapore

# 2. Create a parcel
node index.js create-parcel -i PKG001 -d "Atlanta, GA, USA" -a "Nairobi Post Office" -u EMP001

# 3. Transport the parcel
node index.js transport -i PKG001 -a "Nairobi Airport" -u EMP001
node index.js transport -i PKG001 -a "Singapore Hub" -u EMP003
node index.js transport -i PKG001 -a "Atlanta Distribution Center" -u EMP002
node index.js transport -i PKG001 -a "Atlanta, GA, USA" -u EMP002  # This triggers Distribution event!

# 4. Check parcel history
node index.js history PKG001

# 5. If parcel is damaged during transit
node index.js change-status -i PKG001 -s Damaged -u EMP002 -r "Package arrived with visible damage"
```

## 🔒 Security Features

1. **TLS Encryption**: All communications are encrypted
2. **MSP-based Identity**: Cryptographic identity management
3. **Endorsement Policies**: Transactions require approval from multiple organizations
4. **Immutable Ledger**: All transactions are permanently recorded

## 🧪 Testing the Chaincode

```bash
# Install test dependencies
cd chaincode/parcel
npm install
npm test
```

## 🔍 Monitoring

### View Container Logs
```bash
# Peer logs
docker logs peer0.org1.postal.com

# Orderer logs
docker logs orderer.orderer.postal.com

# Chaincode logs
docker logs $(docker ps -q --filter "name=dev-peer")
```

### Query Ledger State
```bash
# Using CLI container
docker exec -it cli bash

# Query all parcels
peer chaincode query -C postalservices -n parcel -c '{"Args":["getAllParcels"]}'
```

## 🛠️ Troubleshooting

### Common Issues

1. **Docker containers not starting**
   ```bash
   docker-compose down -v
   docker system prune -f
   ./network.sh up
   ```

2. **Chaincode installation fails**
   ```bash
   # Check peer logs
   docker logs peer0.org1.postal.com
   ```

3. **Connection refused errors**
   - Ensure all containers are running: `docker ps`
   - Check network connectivity: `docker network inspect postal-network`

4. **Certificate errors**
   ```bash
   # Regenerate crypto materials
   ./network.sh down
   ./network.sh up
   ```

## 📚 Resources

- [Hyperledger Fabric Documentation](https://hyperledger-fabric.readthedocs.io/)
- [Fabric Samples](https://github.com/hyperledger/fabric-samples)
- [Chaincode Tutorials](https://hyperledger-fabric.readthedocs.io/en/latest/chaincode.html)

## 📄 License

This project is licensed under the Apache License 2.0.

## 👥 Contributors

Built as a demonstration of Hyperledger Fabric capabilities for postal parcel tracking.
