#!/bin/bash

# ============================================================================
# deploy-chaincode.sh - Deploy Parcel Chaincode
# ============================================================================

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

function printMessage() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

function printError() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Variables
CHANNEL_NAME="postalservices"
CC_NAME="parcel"
CC_SRC_PATH="../chaincode/parcel"
CC_VERSION="1.0"
CC_SEQUENCE=1
CC_INIT_FCN="initLedger"
CC_END_POLICY=""
CC_COLL_CONFIG=""
DELAY=3
MAX_RETRY=5

# Set paths
export PATH=${PWD}/../bin:$PATH
export FABRIC_CFG_PATH=${PWD}/config/

# Import utils
. scripts/envVar.sh

# ============================================================================
# Package Chaincode
# ============================================================================
packageChaincode() {
    printMessage "Packaging chaincode ${CC_NAME}..."
    
    set -x
    peer lifecycle chaincode package ${CC_NAME}.tar.gz --path ${CC_SRC_PATH} --lang node --label ${CC_NAME}_${CC_VERSION}
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Chaincode packaging failed"
        exit 1
    fi
    
    printMessage "Chaincode packaged successfully"
}

# ============================================================================
# Install Chaincode on Peer
# ============================================================================
installChaincode() {
    ORG=$1
    PEER=${2:-0}
    
    printMessage "Installing chaincode on Org${ORG} peer${PEER}..."
    
    setGlobals $ORG $PEER
    
    set -x
    peer lifecycle chaincode install ${CC_NAME}.tar.gz
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Chaincode installation failed on Org${ORG} peer${PEER}"
        exit 1
    fi
    
    printMessage "Chaincode installed on Org${ORG} peer${PEER}"
}

# ============================================================================
# Query Installed Chaincode
# ============================================================================
queryInstalled() {
    ORG=$1
    
    setGlobals $ORG
    
    printMessage "Querying installed chaincode on Org${ORG}..."
    
    set -x
    peer lifecycle chaincode queryinstalled >&log.txt
    res=$?
    set +x
    
    cat log.txt
    
    PACKAGE_ID=$(sed -n "/${CC_NAME}_${CC_VERSION}/{s/^Package ID: //; s/, Label:.*$//; p;}" log.txt)
    
    if [ -z "$PACKAGE_ID" ]; then
        printError "Package ID not found for ${CC_NAME}_${CC_VERSION}"
        exit 1
    fi
    
    printMessage "Package ID: ${PACKAGE_ID}"
}

# ============================================================================
# Approve Chaincode for Organization
# ============================================================================
approveForMyOrg() {
    ORG=$1
    
    setGlobals $ORG
    
    printMessage "Approving chaincode definition for Org${ORG}..."
    
    set -x
    peer lifecycle chaincode approveformyorg -o localhost:7050 --ordererTLSHostnameOverride orderer.orderer.postal.com --tls --cafile "$ORDERER_CA" --channelID $CHANNEL_NAME --name ${CC_NAME} --version ${CC_VERSION} --package-id ${PACKAGE_ID} --sequence ${CC_SEQUENCE} ${CC_INIT_FCN:+--init-required} ${CC_END_POLICY} ${CC_COLL_CONFIG}
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Chaincode approval failed for Org${ORG}"
        exit 1
    fi
    
    printMessage "Chaincode approved for Org${ORG}"
}

# ============================================================================
# Check Commit Readiness
# ============================================================================
checkCommitReadiness() {
    ORG=$1
    
    setGlobals $ORG
    
    printMessage "Checking commit readiness..."
    
    set -x
    peer lifecycle chaincode checkcommitreadiness --channelID $CHANNEL_NAME --name ${CC_NAME} --version ${CC_VERSION} --sequence ${CC_SEQUENCE} ${CC_INIT_FCN:+--init-required} ${CC_END_POLICY} ${CC_COLL_CONFIG} --output json
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Commit readiness check failed"
        exit 1
    fi
}

# ============================================================================
# Commit Chaincode Definition
# ============================================================================
commitChaincodeDefinition() {
    printMessage "Committing chaincode definition to channel..."
    
    # Set peer connection parameters for all orgs
    PEER_CONN_PARMS="--peerAddresses localhost:7051 --tlsRootCertFiles ${PEER0_ORG1_CA}"
    PEER_CONN_PARMS="${PEER_CONN_PARMS} --peerAddresses localhost:9051 --tlsRootCertFiles ${PEER0_ORG2_CA}"
    
    setGlobals 1
    
    set -x
    peer lifecycle chaincode commit -o localhost:7050 --ordererTLSHostnameOverride orderer.orderer.postal.com --tls --cafile "$ORDERER_CA" --channelID $CHANNEL_NAME --name ${CC_NAME} ${PEER_CONN_PARMS} --version ${CC_VERSION} --sequence ${CC_SEQUENCE} ${CC_INIT_FCN:+--init-required} ${CC_END_POLICY} ${CC_COLL_CONFIG}
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Chaincode commit failed"
        exit 1
    fi
    
    printMessage "Chaincode committed successfully"
}

# ============================================================================
# Query Committed Chaincode
# ============================================================================
queryCommitted() {
    ORG=$1
    
    setGlobals $ORG
    
    printMessage "Querying committed chaincode..."
    
    local rc=1
    local COUNTER=1
    
    while [ $rc -ne 0 -a $COUNTER -lt $MAX_RETRY ]; do
        sleep $DELAY
        set -x
        peer lifecycle chaincode querycommitted --channelID $CHANNEL_NAME --name ${CC_NAME}
        res=$?
        set +x
        let rc=$res
        COUNTER=$(expr $COUNTER + 1)
    done
}

# ============================================================================
# Initialize Chaincode (if required)
# ============================================================================
chaincodeInvokeInit() {
    printMessage "Initializing chaincode..."
    
    PEER_CONN_PARMS="--peerAddresses localhost:7051 --tlsRootCertFiles ${PEER0_ORG1_CA}"
    PEER_CONN_PARMS="${PEER_CONN_PARMS} --peerAddresses localhost:9051 --tlsRootCertFiles ${PEER0_ORG2_CA}"
    
    setGlobals 1
    
    set -x
    peer chaincode invoke -o localhost:7050 --ordererTLSHostnameOverride orderer.orderer.postal.com --tls --cafile "$ORDERER_CA" -C $CHANNEL_NAME -n ${CC_NAME} ${PEER_CONN_PARMS} --isInit -c '{"function":"initLedger","Args":[]}'
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        printError "Chaincode initialization failed"
        exit 1
    fi
    
    printMessage "Chaincode initialized successfully"
}

# ============================================================================
# Main Execution
# ============================================================================

printMessage "Starting chaincode deployment..."

# Package chaincode
packageChaincode

# Install on all peers
printMessage "Installing chaincode on all peers..."
installChaincode 1 0  # Nairobi
installChaincode 1 1  # Atlanta
installChaincode 2 0  # Singapore

# Query installed and get package ID
queryInstalled 1

# Approve for both orgs
approveForMyOrg 1
approveForMyOrg 2

# Check commit readiness
checkCommitReadiness 1

# Commit chaincode definition
commitChaincodeDefinition

# Query committed
queryCommitted 1

# Initialize chaincode (if init required)
if [ ! -z "$CC_INIT_FCN" ]; then
    chaincodeInvokeInit
fi

printMessage "Chaincode ${CC_NAME} deployed successfully!"
printMessage ""
printMessage "Channel: ${CHANNEL_NAME}"
printMessage "Chaincode: ${CC_NAME}"
printMessage "Version: ${CC_VERSION}"
