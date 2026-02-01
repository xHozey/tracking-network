#!/bin/bash

# ============================================================================
# setAnchorPeer.sh - Set Anchor Peers for Organizations
# ============================================================================

ORG=$1
CHANNEL_NAME=$2

# Import environment
. /opt/gopath/src/github.com/hyperledger/fabric/peer/scripts/envVar.sh

setGlobals $ORG

echo "Fetching channel config for ${CHANNEL_NAME}..."
peer channel fetch config config_block.pb -o orderer.orderer.postal.com:7050 --ordererTLSHostnameOverride orderer.orderer.postal.com -c ${CHANNEL_NAME} --tls --cafile "$ORDERER_CA"

echo "Decoding config block..."
configtxlator proto_decode --input config_block.pb --type common.Block | jq .data.data[0].payload.data.config > config.json

if [ $ORG -eq 1 ]; then
    HOST="peer0.org1.postal.com"
    PORT=7051
    MSPID="Org1MSP"
elif [ $ORG -eq 2 ]; then
    HOST="peer0.org2.postal.com"
    PORT=9051
    MSPID="Org2MSP"
fi

echo "Setting anchor peer for Org${ORG}..."
jq '.channel_group.groups.Application.groups.'${MSPID}'.values += {"AnchorPeers":{"mod_policy": "Admins","value":{"anchor_peers": [{"host": "'${HOST}'","port": '${PORT}'}]},"version": "0"}}' config.json > modified_config.json

configtxlator proto_encode --input config.json --type common.Config --output config.pb
configtxlator proto_encode --input modified_config.json --type common.Config --output modified_config.pb
configtxlator compute_update --channel_id ${CHANNEL_NAME} --original config.pb --updated modified_config.pb --output config_update.pb

configtxlator proto_decode --input config_update.pb --type common.ConfigUpdate | jq . > config_update.json
echo '{"payload":{"header":{"channel_header":{"channel_id":"'${CHANNEL_NAME}'", "type":2}},"data":{"config_update":'$(cat config_update.json)'}}}' | jq . > config_update_in_envelope.json
configtxlator proto_encode --input config_update_in_envelope.json --type common.Envelope --output config_update_in_envelope.pb

echo "Updating channel configuration..."
peer channel update -f config_update_in_envelope.pb -c ${CHANNEL_NAME} -o orderer.orderer.postal.com:7050 --ordererTLSHostnameOverride orderer.orderer.postal.com --tls --cafile "$ORDERER_CA"

echo "Anchor peer set for Org${ORG}"

# Cleanup
rm -f config_block.pb config.json modified_config.json config.pb modified_config.pb config_update.pb config_update.json config_update_in_envelope.json config_update_in_envelope.pb
