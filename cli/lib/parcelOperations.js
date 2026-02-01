/*
 * Parcel Operations Module
 * Chaincode operations for parcel management
 */

'use strict';

const { getContract } = require('./network');

/**
 * Create a new parcel
 */
async function createParcel(gateway, parcelId, destination, currentAddress, createdBy) {
    const contract = await getContract(gateway);
    const result = await contract.submitTransaction('createParcel', parcelId, destination, currentAddress, createdBy);
    return result.toString();
}

/**
 * Get parcel by ID
 */
async function getParcel(gateway, parcelId) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('getParcel', parcelId);
    return result.toString();
}

/**
 * Get all parcels
 */
async function getAllParcels(gateway) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('getAllParcels');
    return result.toString();
}

/**
 * Transport parcel to new address
 */
async function transportParcel(gateway, parcelId, newAddress, updatedBy) {
    const contract = await getContract(gateway);
    
    // Add event listener for Distribution event
    const network = await gateway.getNetwork('postalservices');
    const listener = async (event) => {
        if (event.eventName === 'Distribution') {
            const eventData = JSON.parse(event.payload.toString());
            console.log('\n🎉 Distribution Event Received!');
            console.log(`   Parcel ${eventData.parcelId} has been delivered to ${eventData.destination}`);
        }
    };
    
    await contract.addContractListener(listener);
    
    const result = await contract.submitTransaction('transport', parcelId, newAddress, updatedBy);
    
    // Give time for event to process
    await new Promise(resolve => setTimeout(resolve, 1000));
    
    contract.removeContractListener(listener);
    
    return result.toString();
}

/**
 * Change parcel status
 */
async function changeParcelStatus(gateway, parcelId, newStatus, updatedBy, reason) {
    const contract = await getContract(gateway);
    const result = await contract.submitTransaction('changeStatus', parcelId, newStatus, updatedBy, reason);
    return result.toString();
}

/**
 * Get parcel history
 */
async function getParcelHistory(gateway, parcelId) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('getParcelHistory', parcelId);
    return result.toString();
}

/**
 * Query parcels by status
 */
async function queryParcelsByStatus(gateway, status) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('queryParcelsByStatus', status);
    return result.toString();
}

/**
 * Query parcels by destination
 */
async function queryParcelsByDestination(gateway, destination) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('queryParcelsByDestination', destination);
    return result.toString();
}

/**
 * Check if parcel exists
 */
async function parcelExists(gateway, parcelId) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('parcelExists', parcelId);
    return result.toString() === 'true';
}

module.exports = {
    createParcel,
    getParcel,
    getAllParcels,
    transportParcel,
    changeParcelStatus,
    getParcelHistory,
    queryParcelsByStatus,
    queryParcelsByDestination,
    parcelExists
};
