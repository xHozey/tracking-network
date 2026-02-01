/*
 * Network Connection Module
 * Handles connection to the Hyperledger Fabric network
 */

'use strict';

const { Gateway, Wallets } = require('fabric-network');
const FabricCAServices = require('fabric-ca-client');
const path = require('path');
const fs = require('fs');

// Connection configuration
const CHANNEL_NAME = 'postalservices';
const CHAINCODE_NAME = 'parcel';
const MSP_ID = 'Org1MSP';
const WALLET_PATH = path.join(__dirname, '..', 'wallet');
const CONNECTION_PROFILE_PATH = path.join(__dirname, '..', 'connection-profile.json');

/**
 * Build connection profile from network configuration
 */
function buildConnectionProfile() {
    const networkPath = path.join(__dirname, '..', '..', 'network');
    const org1CryptoPath = path.join(networkPath, 'organizations', 'peerOrganizations', 'org1.postal.com');
    
    const connectionProfile = {
        name: 'postal-network',
        version: '1.0.0',
        client: {
            organization: 'Org1',
            connection: {
                timeout: {
                    peer: {
                        endorser: '300'
                    }
                }
            }
        },
        organizations: {
            Org1: {
                mspid: 'Org1MSP',
                peers: ['peer0.org1.postal.com', 'peer1.org1.postal.com'],
                certificateAuthorities: ['ca.org1.postal.com']
            }
        },
        peers: {
            'peer0.org1.postal.com': {
                url: 'grpcs://localhost:7051',
                tlsCACerts: {
                    path: path.join(org1CryptoPath, 'peers', 'peer0.org1.postal.com', 'tls', 'ca.crt')
                },
                grpcOptions: {
                    'ssl-target-name-override': 'peer0.org1.postal.com',
                    'hostnameOverride': 'peer0.org1.postal.com'
                }
            },
            'peer1.org1.postal.com': {
                url: 'grpcs://localhost:8051',
                tlsCACerts: {
                    path: path.join(org1CryptoPath, 'peers', 'peer1.org1.postal.com', 'tls', 'ca.crt')
                },
                grpcOptions: {
                    'ssl-target-name-override': 'peer1.org1.postal.com',
                    'hostnameOverride': 'peer1.org1.postal.com'
                }
            }
        },
        certificateAuthorities: {
            'ca.org1.postal.com': {
                url: 'https://localhost:7054',
                caName: 'ca.org1.postal.com',
                tlsCACerts: {
                    path: path.join(networkPath, 'organizations', 'fabric-ca', 'org1', 'ca-cert.pem')
                },
                httpOptions: {
                    verify: false
                }
            }
        }
    };

    return connectionProfile;
}

/**
 * Get or create wallet
 */
async function getWallet() {
    let wallet;
    
    if (fs.existsSync(WALLET_PATH)) {
        wallet = await Wallets.newFileSystemWallet(WALLET_PATH);
    } else {
        wallet = await Wallets.newFileSystemWallet(WALLET_PATH);
    }
    
    return wallet;
}

/**
 * Enroll admin user if not already enrolled
 */
async function enrollAdmin(wallet, connectionProfile) {
    const identity = await wallet.get('admin');
    if (identity) {
        console.log('Admin identity already exists in wallet');
        return;
    }

    const caInfo = connectionProfile.certificateAuthorities['ca.org1.postal.com'];
    const caTLSCACerts = fs.readFileSync(caInfo.tlsCACerts.path);
    const ca = new FabricCAServices(caInfo.url, { trustedRoots: caTLSCACerts, verify: false }, caInfo.caName);

    const enrollment = await ca.enroll({ enrollmentID: 'admin', enrollmentSecret: 'adminpw' });
    const x509Identity = {
        credentials: {
            certificate: enrollment.certificate,
            privateKey: enrollment.key.toBytes(),
        },
        mspId: MSP_ID,
        type: 'X.509',
    };
    await wallet.put('admin', x509Identity);
    console.log('Successfully enrolled admin and imported into wallet');
}

/**
 * Register and enroll a new user
 */
async function registerUser(wallet, connectionProfile, userId) {
    const userIdentity = await wallet.get(userId);
    if (userIdentity) {
        console.log(`User ${userId} already exists in wallet`);
        return;
    }

    const adminIdentity = await wallet.get('admin');
    if (!adminIdentity) {
        throw new Error('Admin identity not found. Please enroll admin first.');
    }

    const caInfo = connectionProfile.certificateAuthorities['ca.org1.postal.com'];
    const caTLSCACerts = fs.readFileSync(caInfo.tlsCACerts.path);
    const ca = new FabricCAServices(caInfo.url, { trustedRoots: caTLSCACerts, verify: false }, caInfo.caName);

    const provider = wallet.getProviderRegistry().getProvider(adminIdentity.type);
    const adminUser = await provider.getUserContext(adminIdentity, 'admin');

    const secret = await ca.register({
        affiliation: '',
        enrollmentID: userId,
        role: 'client'
    }, adminUser);

    const enrollment = await ca.enroll({
        enrollmentID: userId,
        enrollmentSecret: secret
    });

    const x509Identity = {
        credentials: {
            certificate: enrollment.certificate,
            privateKey: enrollment.key.toBytes(),
        },
        mspId: MSP_ID,
        type: 'X.509',
    };
    await wallet.put(userId, x509Identity);
    console.log(`Successfully registered and enrolled user ${userId}`);
}

/**
 * Connect to the Fabric network
 */
async function connect(userId = 'admin') {
    try {
        const connectionProfile = buildConnectionProfile();
        const wallet = await getWallet();

        // Ensure admin is enrolled
        await enrollAdmin(wallet, connectionProfile);

        // Check if user exists, if not use admin
        const identity = await wallet.get(userId);
        if (!identity) {
            console.log(`Using admin identity (user ${userId} not found)`);
            userId = 'admin';
        }

        const gateway = new Gateway();
        await gateway.connect(connectionProfile, {
            wallet,
            identity: userId,
            discovery: { enabled: true, asLocalhost: true }
        });

        return gateway;

    } catch (error) {
        console.error(`Failed to connect to network: ${error}`);
        throw error;
    }
}

/**
 * Get contract instance
 */
async function getContract(gateway) {
    const network = await gateway.getNetwork(CHANNEL_NAME);
    return network.getContract(CHAINCODE_NAME);
}

/**
 * Disconnect from network
 */
async function disconnect(gateway) {
    if (gateway) {
        gateway.disconnect();
    }
}

module.exports = {
    connect,
    disconnect,
    getContract,
    getWallet,
    registerUser,
    buildConnectionProfile,
    CHANNEL_NAME,
    CHAINCODE_NAME,
    MSP_ID
};
