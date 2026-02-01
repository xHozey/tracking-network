#!/bin/bash

# ============================================================================
# register-enroll.sh - Register and enroll identities using Fabric CA
# Part of Postal Services Network
# ============================================================================

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

function printMessage() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

function printWarning() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

function printError() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Set environment variables
export PATH=${PWD}/../bin:$PATH
export FABRIC_CA_CLIENT_HOME=${PWD}/organizations

# ============================================================================
# Create Org1 MSP
# ============================================================================
function createOrg1() {
    printMessage "Creating Org1 Identities (Nairobi & Atlanta)"

    mkdir -p organizations/peerOrganizations/org1.postal.com/

    export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/peerOrganizations/org1.postal.com/

    # Enroll the CA admin
    printMessage "Enrolling the CA admin for Org1"
    fabric-ca-client enroll -u https://admin:adminpw@localhost:7054 --caname ca.org1.postal.com --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    echo 'NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/localhost-7054-ca-org1-postal-com.pem
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/localhost-7054-ca-org1-postal-com.pem
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/localhost-7054-ca-org1-postal-com.pem
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/localhost-7054-ca-org1-postal-com.pem
    OrganizationalUnitIdentifier: orderer' > "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/config.yaml"

    # Copy CA cert to msp/cacerts
    mkdir -p "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/cacerts"
    cp "${PWD}/organizations/fabric-ca/org1/ca-cert.pem" "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/cacerts/localhost-7054-ca-org1-postal-com.pem"

    # Register peer0 (Nairobi)
    printMessage "Registering peer0 (Nairobi)"
    fabric-ca-client register --caname ca.org1.postal.com --id.name peer0 --id.secret peer0pw --id.type peer --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Register peer1 (Atlanta)
    printMessage "Registering peer1 (Atlanta)"
    fabric-ca-client register --caname ca.org1.postal.com --id.name peer1 --id.secret peer1pw --id.type peer --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Register user
    printMessage "Registering user for Org1"
    fabric-ca-client register --caname ca.org1.postal.com --id.name user1 --id.secret user1pw --id.type client --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Register org admin
    printMessage "Registering admin for Org1"
    fabric-ca-client register --caname ca.org1.postal.com --id.name org1admin --id.secret org1adminpw --id.type admin --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Enroll peer0 (Nairobi)
    printMessage "Enrolling peer0 (Nairobi)"
    mkdir -p organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com
    fabric-ca-client enroll -u https://peer0:peer0pw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/msp/config.yaml"

    # Enroll peer0 TLS
    printMessage "Enrolling peer0 TLS"
    fabric-ca-client enroll -u https://peer0:peer0pw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls" --enrollment.profile tls --csr.hosts peer0.org1.postal.com --csr.hosts localhost --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Copy TLS certs for peer0
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/tlscacerts/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/ca.crt"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/signcerts/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/server.crt"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/keystore/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer0.org1.postal.com/tls/server.key"

    # Enroll peer1 (Atlanta)
    printMessage "Enrolling peer1 (Atlanta)"
    mkdir -p organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com
    fabric-ca-client enroll -u https://peer1:peer1pw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/msp/config.yaml"

    # Enroll peer1 TLS
    printMessage "Enrolling peer1 TLS"
    fabric-ca-client enroll -u https://peer1:peer1pw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls" --enrollment.profile tls --csr.hosts peer1.org1.postal.com --csr.hosts localhost --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"

    # Copy TLS certs for peer1
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/tlscacerts/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/ca.crt"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/signcerts/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/server.crt"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/keystore/"* "${PWD}/organizations/peerOrganizations/org1.postal.com/peers/peer1.org1.postal.com/tls/server.key"

    # Enroll user
    printMessage "Enrolling User1 for Org1"
    mkdir -p organizations/peerOrganizations/org1.postal.com/users/User1@org1.postal.com
    fabric-ca-client enroll -u https://user1:user1pw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/users/User1@org1.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org1.postal.com/users/User1@org1.postal.com/msp/config.yaml"

    # Enroll org admin
    printMessage "Enrolling Admin for Org1"
    mkdir -p organizations/peerOrganizations/org1.postal.com/users/Admin@org1.postal.com
    fabric-ca-client enroll -u https://org1admin:org1adminpw@localhost:7054 --caname ca.org1.postal.com -M "${PWD}/organizations/peerOrganizations/org1.postal.com/users/Admin@org1.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org1/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org1.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org1.postal.com/users/Admin@org1.postal.com/msp/config.yaml"

    printMessage "Org1 identities created successfully"
}

# ============================================================================
# Create Org2 MSP
# ============================================================================
function createOrg2() {
    printMessage "Creating Org2 Identities (Singapore)"

    mkdir -p organizations/peerOrganizations/org2.postal.com/

    export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/peerOrganizations/org2.postal.com/

    # Enroll the CA admin
    printMessage "Enrolling the CA admin for Org2"
    fabric-ca-client enroll -u https://admin:adminpw@localhost:8054 --caname ca.org2.postal.com --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"

    echo 'NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/localhost-8054-ca-org2-postal-com.pem
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/localhost-8054-ca-org2-postal-com.pem
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/localhost-8054-ca-org2-postal-com.pem
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/localhost-8054-ca-org2-postal-com.pem
    OrganizationalUnitIdentifier: orderer' > "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/config.yaml"

    # Copy CA cert
    mkdir -p "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/cacerts"
    cp "${PWD}/organizations/fabric-ca/org2/ca-cert.pem" "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/cacerts/localhost-8054-ca-org2-postal-com.pem"

    # Register peer0 (Singapore)
    printMessage "Registering peer0 (Singapore)"
    fabric-ca-client register --caname ca.org2.postal.com --id.name peer0 --id.secret peer0pw --id.type peer --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"

    # Register user
    printMessage "Registering user for Org2"
    fabric-ca-client register --caname ca.org2.postal.com --id.name user1 --id.secret user1pw --id.type client --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"

    # Register org admin
    printMessage "Registering admin for Org2"
    fabric-ca-client register --caname ca.org2.postal.com --id.name org2admin --id.secret org2adminpw --id.type admin --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"

    # Enroll peer0 (Singapore)
    printMessage "Enrolling peer0 (Singapore)"
    mkdir -p organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com
    fabric-ca-client enroll -u https://peer0:peer0pw@localhost:8054 --caname ca.org2.postal.com -M "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/msp/config.yaml"

    # Enroll peer0 TLS
    printMessage "Enrolling peer0 TLS"
    fabric-ca-client enroll -u https://peer0:peer0pw@localhost:8054 --caname ca.org2.postal.com -M "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls" --enrollment.profile tls --csr.hosts peer0.org2.postal.com --csr.hosts localhost --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"

    # Copy TLS certs
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/tlscacerts/"* "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/ca.crt"
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/signcerts/"* "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/server.crt"
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/keystore/"* "${PWD}/organizations/peerOrganizations/org2.postal.com/peers/peer0.org2.postal.com/tls/server.key"

    # Enroll user
    printMessage "Enrolling User1 for Org2"
    mkdir -p organizations/peerOrganizations/org2.postal.com/users/User1@org2.postal.com
    fabric-ca-client enroll -u https://user1:user1pw@localhost:8054 --caname ca.org2.postal.com -M "${PWD}/organizations/peerOrganizations/org2.postal.com/users/User1@org2.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org2.postal.com/users/User1@org2.postal.com/msp/config.yaml"

    # Enroll org admin
    printMessage "Enrolling Admin for Org2"
    mkdir -p organizations/peerOrganizations/org2.postal.com/users/Admin@org2.postal.com
    fabric-ca-client enroll -u https://org2admin:org2adminpw@localhost:8054 --caname ca.org2.postal.com -M "${PWD}/organizations/peerOrganizations/org2.postal.com/users/Admin@org2.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/org2/ca-cert.pem"
    cp "${PWD}/organizations/peerOrganizations/org2.postal.com/msp/config.yaml" "${PWD}/organizations/peerOrganizations/org2.postal.com/users/Admin@org2.postal.com/msp/config.yaml"

    printMessage "Org2 identities created successfully"
}

# ============================================================================
# Create Orderer Org MSP
# ============================================================================
function createOrderer() {
    printMessage "Creating Orderer Org Identities"

    mkdir -p organizations/ordererOrganizations/orderer.postal.com/

    export FABRIC_CA_CLIENT_HOME=${PWD}/organizations/ordererOrganizations/orderer.postal.com/

    # Enroll the CA admin
    printMessage "Enrolling the CA admin for Orderer"
    fabric-ca-client enroll -u https://admin:adminpw@localhost:9054 --caname ca.orderer.postal.com --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"

    echo 'NodeOUs:
  Enable: true
  ClientOUIdentifier:
    Certificate: cacerts/localhost-9054-ca-orderer-postal-com.pem
    OrganizationalUnitIdentifier: client
  PeerOUIdentifier:
    Certificate: cacerts/localhost-9054-ca-orderer-postal-com.pem
    OrganizationalUnitIdentifier: peer
  AdminOUIdentifier:
    Certificate: cacerts/localhost-9054-ca-orderer-postal-com.pem
    OrganizationalUnitIdentifier: admin
  OrdererOUIdentifier:
    Certificate: cacerts/localhost-9054-ca-orderer-postal-com.pem
    OrganizationalUnitIdentifier: orderer' > "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/config.yaml"

    # Copy CA cert
    mkdir -p "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/cacerts"
    mkdir -p "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/tlscacerts"
    cp "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem" "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/cacerts/localhost-9054-ca-orderer-postal-com.pem"
    cp "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem" "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/tlscacerts/tlsca.orderer.postal.com-cert.pem"

    # Register orderer
    printMessage "Registering orderer"
    fabric-ca-client register --caname ca.orderer.postal.com --id.name orderer --id.secret ordererpw --id.type orderer --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"

    # Register orderer admin
    printMessage "Registering orderer admin"
    fabric-ca-client register --caname ca.orderer.postal.com --id.name ordererAdmin --id.secret ordererAdminpw --id.type admin --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"

    # Enroll orderer
    printMessage "Enrolling orderer"
    mkdir -p organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com
    fabric-ca-client enroll -u https://orderer:ordererpw@localhost:9054 --caname ca.orderer.postal.com -M "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/config.yaml" "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/msp/config.yaml"

    # Enroll orderer TLS
    printMessage "Enrolling orderer TLS"
    fabric-ca-client enroll -u https://orderer:ordererpw@localhost:9054 --caname ca.orderer.postal.com -M "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls" --enrollment.profile tls --csr.hosts orderer.orderer.postal.com --csr.hosts localhost --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"

    # Copy TLS certs
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/tlscacerts/"* "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/ca.crt"
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/signcerts/"* "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/server.crt"
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/keystore/"* "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/server.key"

    # Copy TLS CA cert to orderer msp
    mkdir -p "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/msp/tlscacerts"
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/tls/tlscacerts/"* "${PWD}/organizations/ordererOrganizations/orderer.postal.com/orderers/orderer.orderer.postal.com/msp/tlscacerts/tlsca.orderer.postal.com-cert.pem"

    # Enroll orderer admin
    printMessage "Enrolling Admin for Orderer"
    mkdir -p organizations/ordererOrganizations/orderer.postal.com/users/Admin@orderer.postal.com
    fabric-ca-client enroll -u https://ordererAdmin:ordererAdminpw@localhost:9054 --caname ca.orderer.postal.com -M "${PWD}/organizations/ordererOrganizations/orderer.postal.com/users/Admin@orderer.postal.com/msp" --tls.certfiles "${PWD}/organizations/fabric-ca/ordererOrg/ca-cert.pem"
    cp "${PWD}/organizations/ordererOrganizations/orderer.postal.com/msp/config.yaml" "${PWD}/organizations/ordererOrganizations/orderer.postal.com/users/Admin@orderer.postal.com/msp/config.yaml"

    printMessage "Orderer identities created successfully"
}

# Main execution
createOrg1
createOrg2
createOrderer

printMessage "All identities have been created successfully!"
