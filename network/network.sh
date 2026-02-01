#!/bin/bash

# ============================================================================
# network.sh - Main Network Management Script
# Postal Services Hyperledger Fabric Network
# ============================================================================

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

function printBanner() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════════╗"
    echo "║         Postal Services - Hyperledger Fabric Network          ║"
    echo "║                                                               ║"
    echo "║  Peers:                                                       ║"
    echo "║    • Nairobi (Org1)    - peer0.org1.postal.com:7051          ║"
    echo "║    • Atlanta (Org1)    - peer1.org1.postal.com:8051          ║"
    echo "║    • Singapore (Org2)  - peer0.org2.postal.com:9051          ║"
    echo "║                                                               ║"
    echo "║  Channel: PostalServices                                      ║"
    echo "╚═══════════════════════════════════════════════════════════════╝"
    echo -e "${NC}"
}

function printMessage() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

function printWarning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

function printError() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Variables
COMPOSE_FILE=docker-compose.yaml
CHANNEL_NAME="postalservices"
CC_NAME="parcel"
IMAGETAG="2.5"
CA_IMAGETAG="1.5"

# Export paths
export PATH=${PWD}/../bin:$PATH
export FABRIC_CFG_PATH=${PWD}/configtx
export VERBOSE=false

# ============================================================================
# Clean up network
# ============================================================================
function networkDown() {
    printMessage "Stopping and removing containers..."
    
    docker-compose -f $COMPOSE_FILE down --volumes --remove-orphans 2>/dev/null || true
    
    # Remove chaincode containers
    docker rm -f $(docker ps -aq --filter "name=dev-peer*") 2>/dev/null || true
    
    # Remove chaincode images
    docker rmi -f $(docker images -aq --filter "reference=dev-peer*") 2>/dev/null || true
    
    # Remove generated crypto material
    printMessage "Removing generated crypto material..."
    rm -rf organizations/peerOrganizations
    rm -rf organizations/ordererOrganizations
    rm -rf organizations/fabric-ca/org1/msp
    rm -rf organizations/fabric-ca/org1/tls-cert.pem
    rm -rf organizations/fabric-ca/org1/ca-cert.pem
    rm -rf organizations/fabric-ca/org1/IssuerPublicKey
    rm -rf organizations/fabric-ca/org1/IssuerRevocationPublicKey
    rm -rf organizations/fabric-ca/org1/fabric-ca-server.db
    rm -rf organizations/fabric-ca/org2/msp
    rm -rf organizations/fabric-ca/org2/tls-cert.pem
    rm -rf organizations/fabric-ca/org2/ca-cert.pem
    rm -rf organizations/fabric-ca/org2/IssuerPublicKey
    rm -rf organizations/fabric-ca/org2/IssuerRevocationPublicKey
    rm -rf organizations/fabric-ca/org2/fabric-ca-server.db
    rm -rf organizations/fabric-ca/ordererOrg/msp
    rm -rf organizations/fabric-ca/ordererOrg/tls-cert.pem
    rm -rf organizations/fabric-ca/ordererOrg/ca-cert.pem
    rm -rf organizations/fabric-ca/ordererOrg/IssuerPublicKey
    rm -rf organizations/fabric-ca/ordererOrg/IssuerRevocationPublicKey
    rm -rf organizations/fabric-ca/ordererOrg/fabric-ca-server.db
    
    # Remove channel artifacts
    rm -rf channel-artifacts
    
    # Remove chaincode packages
    rm -f *.tar.gz
    rm -f log.txt
    
    printMessage "Network stopped and cleaned"
}

# ============================================================================
# Start Certificate Authorities
# ============================================================================
function startCA() {
    printMessage "Starting Certificate Authorities..."
    
    # Create directories for CA
    mkdir -p organizations/fabric-ca/org1
    mkdir -p organizations/fabric-ca/org2
    mkdir -p organizations/fabric-ca/ordererOrg
    
    # Start only CA containers first
    docker-compose -f $COMPOSE_FILE up -d ca.org1.postal.com ca.org2.postal.com ca.orderer.postal.com
    
    printMessage "Waiting for CA containers to start..."
    sleep 5
    
    printMessage "Certificate Authorities started"
}

# ============================================================================
# Create crypto material using CA
# ============================================================================
function createCryptoMaterial() {
    printMessage "Creating crypto material using Fabric CA..."
    
    # Wait for CA to be ready
    printMessage "Waiting for CA servers to be ready..."
    sleep 5
    
    # Run enrollment script
    . scripts/register-enroll.sh
    
    printMessage "Crypto material created successfully"
}

# ============================================================================
# Generate channel genesis block (for channel participation API)
# ============================================================================
function generateGenesisBlock() {
    printMessage "Generating channel genesis block..."
    
    mkdir -p channel-artifacts
    
    # With Fabric 2.5 channel participation API, we create the channel block directly
    set -x
    configtxgen -profile PostalServicesChannel -outputBlock ./channel-artifacts/${CHANNEL_NAME}.block -channelID ${CHANNEL_NAME}
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Failed to generate channel genesis block"
        exit 1
    fi
    
    printMessage "Channel genesis block generated"
}

# ============================================================================
# Start network containers
# ============================================================================
function startNetwork() {
    printMessage "Starting network containers..."
    
    docker-compose -f $COMPOSE_FILE up -d orderer.orderer.postal.com peer0.org1.postal.com peer1.org1.postal.com peer0.org2.postal.com cli
    
    printMessage "Waiting for network containers to start..."
    sleep 5
    
    printMessage "Network containers started"
}

# ============================================================================
# Create channel
# ============================================================================
function createChannel() {
    printMessage "Creating channel: ${CHANNEL_NAME}..."
    
    . scripts/create-channel.sh
    
    printMessage "Channel ${CHANNEL_NAME} created and peers joined"
}

# ============================================================================
# Deploy chaincode
# ============================================================================
function deployChaincode() {
    printMessage "Deploying chaincode: ${CC_NAME}..."
    
    . scripts/deploy-chaincode.sh
    
    printMessage "Chaincode ${CC_NAME} deployed"
}

# ============================================================================
# Network Up - Full deployment
# ============================================================================
function networkUp() {
    printBanner
    
    # Check prerequisites
    checkPrereqs
    
    # Clean any existing network
    networkDown
    
    # Start CA
    startCA
    
    # Create crypto material
    createCryptoMaterial
    
    # Generate genesis block
    generateGenesisBlock
    
    # Start network
    startNetwork
    
    # Create channel
    createChannel
    
    # Deploy chaincode
    deployChaincode
    
    printMessage ""
    printMessage "=========================================="
    printMessage "  Network is ready!"
    printMessage "=========================================="
    printMessage ""
    printMessage "Channel: ${CHANNEL_NAME}"
    printMessage "Chaincode: ${CC_NAME}"
    printMessage ""
    printMessage "Peers:"
    printMessage "  - Nairobi (Org1):   localhost:7051"
    printMessage "  - Atlanta (Org1):   localhost:8051"
    printMessage "  - Singapore (Org2): localhost:9051"
    printMessage ""
    printMessage "Use the CLI application in ../cli to interact with the network"
}

# ============================================================================
# Check prerequisites
# ============================================================================
function checkPrereqs() {
    printMessage "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        printError "Docker is not installed"
        exit 1
    fi
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        printError "Docker Compose is not installed"
        exit 1
    fi
    
    # Check Fabric binaries
    if ! command -v peer &> /dev/null; then
        printWarning "Fabric binaries not found in PATH"
        printMessage "Downloading Fabric binaries..."
        curl -sSL https://bit.ly/2ysbOFE | bash -s -- 2.5.0 1.5.5 -d -s
    fi
    
    printMessage "Prerequisites check passed"
}

# ============================================================================
# Display help
# ============================================================================
function printHelp() {
    echo "Usage: ./network.sh <command>"
    echo ""
    echo "Commands:"
    echo "  up        - Start the network and deploy chaincode"
    echo "  down      - Stop and clean the network"
    echo "  restart   - Restart the network"
    echo "  status    - Show network status"
    echo "  help      - Show this help message"
    echo ""
}

# ============================================================================
# Show network status
# ============================================================================
function networkStatus() {
    printBanner
    
    printMessage "Container Status:"
    docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}" --filter "network=postal-network"
}

# ============================================================================
# Main
# ============================================================================

# Parse command
case "$1" in
    up)
        networkUp
        ;;
    down)
        networkDown
        ;;
    restart)
        networkDown
        networkUp
        ;;
    status)
        networkStatus
        ;;
    help)
        printHelp
        ;;
    *)
        printHelp
        exit 1
        ;;
esac
