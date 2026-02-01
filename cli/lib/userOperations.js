/*
 * User Operations Module
 * Chaincode operations for user management
 */

'use strict';

const { getContract } = require('./network');

/**
 * Create a new user
 */
async function createUser(gateway, userId, name, role, location) {
    const contract = await getContract(gateway);
    const result = await contract.submitTransaction('createUser', userId, name, role, location);
    return result.toString();
}

/**
 * Get user by ID
 */
async function getUser(gateway, userId) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('getUser', userId);
    return result.toString();
}

/**
 * Get all users
 */
async function getAllUsers(gateway) {
    const contract = await getContract(gateway);
    const result = await contract.evaluateTransaction('getAllUsers');
    return result.toString();
}

module.exports = {
    createUser,
    getUser,
    getAllUsers
};
