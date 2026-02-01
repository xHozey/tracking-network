#!/bin/bash

# ============================================================================
# envVar.sh - Environment Variables for Postal Services Network
# ============================================================================

# Set Global Variables
export CORE_PEER_TLS_ENABLED=true
export ORDERER_CA=${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/ca.crt
export ORDERER_ADMIN_TLS_SIGN_CERT=${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/server.crt
export ORDERER_ADMIN_TLS_PRIVATE_KEY=${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/server.key

# Org1 Paths
export PEER0_ORG1_CA=${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/ca.crt
export PEER1_ORG1_CA=${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/ca.crt

# Org2 Paths
export PEER0_ORG2_CA=${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/ca.crt

# ============================================================================
# Set environment variables for the peer org
# ============================================================================
setGlobals() {
    local USING_ORG=""
    local PEER_NUM=${2:-0}
    
    if [ -z "$OVERRIDE_ORG" ]; then
        USING_ORG=$1
    else
        USING_ORG="${OVERRIDE_ORG}"
    fi
    
    echo "Using organization ${USING_ORG}, peer ${PEER_NUM}"
    
    if [ $USING_ORG -eq 1 ]; then
        export CORE_PEER_LOCALMSPID="Org1MSP"
        export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org1.postal.com/users/Admin@org1.postal.com/msp
        
        if [ $PEER_NUM -eq 0 ]; then
            # Nairobi peer
            export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG1_CA
            export CORE_PEER_ADDRESS=localhost:7051
        else
            # Atlanta peer
            export CORE_PEER_TLS_ROOTCERT_FILE=$PEER1_ORG1_CA
            export CORE_PEER_ADDRESS=localhost:8051
        fi
        
    elif [ $USING_ORG -eq 2 ]; then
        # Singapore peer
        export CORE_PEER_LOCALMSPID="Org2MSP"
        export CORE_PEER_TLS_ROOTCERT_FILE=$PEER0_ORG2_CA
        export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/peerOrganizations/org2.postal.com/users/Admin@org2.postal.com/msp
        export CORE_PEER_ADDRESS=localhost:9051
        
    else
        echo "Unknown organization: ${USING_ORG}"
        exit 1
    fi

    if [ "$VERBOSE" = "true" ]; then
        env | grep CORE
    fi
}

# ============================================================================
# Set environment variables for orderer
# ============================================================================
setOrdererGlobals() {
    export CORE_PEER_LOCALMSPID="OrdererMSP"
    export CORE_PEER_MSPCONFIGPATH=${PWD}/organizations/ordererOrganizations/orderer.postal.com/users/Admin@orderer.postal.com/msp
}

# ============================================================================
# Verify the result of the last executed command
# ============================================================================
verifyResult() {
    if [ $1 -ne 0 ]; then
        echo "!!!!!!!!!!!!!!! "$2" !!!!!!!!!!!!!!!!"
        exit 1
    fi
}
