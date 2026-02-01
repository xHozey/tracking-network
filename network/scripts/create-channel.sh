#!/bin/bash

# ============================================================================
# create-channel.sh - Create PostalServices Channel
# ============================================================================

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

function printMessage() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

# Channel name
CHANNEL_NAME="postalservices"
DELAY=3
MAX_RETRY=5
VERBOSE=false

# Set paths
export PATH=${PWD}/../bin:${PWD}:$PATH

# Import utils (don't set FABRIC_CFG_PATH yet, we need different paths for different commands)
FABRIC_CFG_PATH_CONFIGTX=${PWD}/configtx
FABRIC_CFG_PATH_PEER=${PWD}/config
. scripts/envVar.sh

# ============================================================================
# Create Channel Genesis Block
# ============================================================================
createChannelGenesisBlock() {
    printMessage "Creating channel genesis block for ${CHANNEL_NAME}"
    
    export FABRIC_CFG_PATH=${FABRIC_CFG_PATH_CONFIGTX}
    set -x
    configtxgen -profile PostalServicesChannel -outputBlock ./channel-artifacts/${CHANNEL_NAME}.block -channelID $CHANNEL_NAME
    res=$?
    set +x
    
    if [ $res -ne 0 ]; then
        echo "Failed to create channel genesis block"
        exit 1
    fi
}

# ============================================================================
# Create Channel
# ============================================================================
createChannel() {
    printMessage "Creating channel ${CHANNEL_NAME}"
    
    setGlobals 1
    
    local rc=1
    local COUNTER=1
    
    while [ $rc -ne 0 -a $COUNTER -lt $MAX_RETRY ]; do
        sleep $DELAY
        set -x
        osnadmin channel join --channelID $CHANNEL_NAME --config-block ./channel-artifacts/${CHANNEL_NAME}.block -o localhost:7053 --ca-file "$ORDERER_CA" --client-cert "$ORDERER_ADMIN_TLS_SIGN_CERT" --client-key "$ORDERER_ADMIN_TLS_PRIVATE_KEY"
        res=$?
        set +x
        let rc=$res
        COUNTER=$(expr $COUNTER + 1)
    done
    
    if [ $rc -ne 0 ]; then
        echo "Channel creation failed after $MAX_RETRY attempts"
        exit 1
    fi
}

# ============================================================================
# Join Peer to Channel
# ============================================================================
joinChannel() {
    ORG=$1
    PEER=$2
    
    printMessage "Joining peer${PEER} of Org${ORG} to channel ${CHANNEL_NAME}"
    
    export FABRIC_CFG_PATH=${FABRIC_CFG_PATH_PEER}
    setGlobals $ORG $PEER
    
    local rc=1
    local COUNTER=1
    
    while [ $rc -ne 0 -a $COUNTER -lt $MAX_RETRY ]; do
        sleep $DELAY
        set -x
        peer channel join -b ./channel-artifacts/${CHANNEL_NAME}.block
        res=$?
        set +x
        let rc=$res
        COUNTER=$(expr $COUNTER + 1)
    done
    
    if [ $rc -ne 0 ]; then
        echo "Peer join failed after $MAX_RETRY attempts"
        exit 1
    fi
}

# ============================================================================
# Set Anchor Peers
# ============================================================================
setAnchorPeer() {
    ORG=$1
    
    printMessage "Setting anchor peer for Org${ORG}"
    
    docker exec cli ./scripts/setAnchorPeer.sh $ORG $CHANNEL_NAME
}

# ============================================================================
# Main Execution
# ============================================================================

# Create channel artifacts directory
mkdir -p channel-artifacts

# Create the channel genesis block
createChannelGenesisBlock

# Create channel
createChannel

# Join all peers to channel
printMessage "Joining Org1 peers to channel..."
joinChannel 1 0  # Nairobi
joinChannel 1 1  # Atlanta

printMessage "Joining Org2 peer to channel..."
joinChannel 2 0  # Singapore

# Set anchor peers
printMessage "Setting anchor peers..."
setAnchorPeer 1
setAnchorPeer 2

printMessage "Channel ${CHANNEL_NAME} created and all peers joined successfully!"
