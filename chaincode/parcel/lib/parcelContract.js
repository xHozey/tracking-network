/*
 * Parcel Contract - Smart Contract for Postal Parcel Tracking
 * 
 * This chaincode manages:
 * - Parcel assets (destination, currentAddress, status)
 * - Transport transactions (address changes)
 * - Status tracking (Good -> Damaged -> Destroyed)
 * - User management (postal employees)
 * - Distribution events
 */

'use strict';

const { Contract, Context } = require('fabric-contract-api');

// Parcel status enum - can only transition one way
const ParcelStatus = {
    GOOD: 'Good',
    DAMAGED: 'Damaged',
    DESTROYED: 'Destroyed'
};

// Status transition order (index represents progression)
const STATUS_ORDER = [ParcelStatus.GOOD, ParcelStatus.DAMAGED, ParcelStatus.DESTROYED];

class ParcelContract extends Contract {

    constructor() {
        super('ParcelContract');
    }

    /**
     * Initialize the chaincode ledger
     * @param {Context} ctx - Transaction context
     */
    async initLedger(ctx) {
        console.info('============= Initializing Postal Services Ledger =============');
        
        // Initialize with sample data if needed
        const sampleParcels = [
            {
                id: 'PARCEL001',
                destination: 'Atlanta',
                currentAddress: 'Nairobi Sorting Center',
                status: ParcelStatus.GOOD,
                createdBy: 'admin',
                createdAt: new Date().toISOString(),
                history: []
            }
        ];

        for (const parcel of sampleParcels) {
            parcel.docType = 'parcel';
            await ctx.stub.putState(parcel.id, Buffer.from(JSON.stringify(parcel)));
            console.info(`Parcel ${parcel.id} initialized`);
        }

        console.info('============= Ledger Initialized =============');
    }

    /**
     * Create a new postal employee user
     * @param {Context} ctx - Transaction context
     * @param {string} userId - Unique user ID
     * @param {string} name - User's full name
     * @param {string} role - User role (employee, admin)
     * @param {string} location - User's assigned location
     */
    async createUser(ctx, userId, name, role, location) {
        console.info(`============= Creating User ${userId} =============`);

        // Check if user already exists
        const existingUser = await ctx.stub.getState(userId);
        if (existingUser && existingUser.length > 0) {
            throw new Error(`User ${userId} already exists`);
        }

        const user = {
            docType: 'user',
            id: userId,
            name: name,
            role: role,
            location: location,
            createdAt: new Date().toISOString(),
            active: true
        };

        await ctx.stub.putState(userId, Buffer.from(JSON.stringify(user)));
        
        return JSON.stringify(user);
    }

    /**
     * Get user by ID
     * @param {Context} ctx - Transaction context
     * @param {string} userId - User ID to retrieve
     */
    async getUser(ctx, userId) {
        const userJSON = await ctx.stub.getState(userId);
        if (!userJSON || userJSON.length === 0) {
            throw new Error(`User ${userId} does not exist`);
        }
        return userJSON.toString();
    }

    /**
     * Create a new parcel
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Unique parcel ID
     * @param {string} destination - Final destination address
     * @param {string} currentAddress - Current location/address
     * @param {string} createdBy - User ID of creator
     */
    async createParcel(ctx, parcelId, destination, currentAddress, createdBy) {
        console.info(`============= Creating Parcel ${parcelId} =============`);

        // Check if parcel already exists
        const existingParcel = await ctx.stub.getState(parcelId);
        if (existingParcel && existingParcel.length > 0) {
            throw new Error(`Parcel ${parcelId} already exists`);
        }

        // Verify user exists
        const userJSON = await ctx.stub.getState(createdBy);
        if (!userJSON || userJSON.length === 0) {
            throw new Error(`User ${createdBy} does not exist. Create user first.`);
        }

        const parcel = {
            docType: 'parcel',
            id: parcelId,
            destination: destination,
            currentAddress: currentAddress,
            status: ParcelStatus.GOOD,
            createdBy: createdBy,
            createdAt: new Date().toISOString(),
            updatedAt: new Date().toISOString(),
            history: [{
                action: 'CREATED',
                address: currentAddress,
                status: ParcelStatus.GOOD,
                timestamp: new Date().toISOString(),
                updatedBy: createdBy
            }]
        };

        await ctx.stub.putState(parcelId, Buffer.from(JSON.stringify(parcel)));
        
        return JSON.stringify(parcel);
    }

    /**
     * Get parcel by ID
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID to retrieve
     */
    async getParcel(ctx, parcelId) {
        const parcelJSON = await ctx.stub.getState(parcelId);
        if (!parcelJSON || parcelJSON.length === 0) {
            throw new Error(`Parcel ${parcelId} does not exist`);
        }
        return parcelJSON.toString();
    }

    /**
     * Transport - Change the address of a parcel
     * Emits a "Distribution" event when parcel reaches final destination
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID
     * @param {string} newAddress - New current address
     * @param {string} updatedBy - User ID making the change
     */
    async transport(ctx, parcelId, newAddress, updatedBy) {
        console.info(`============= Transporting Parcel ${parcelId} =============`);

        // Get existing parcel
        const parcelJSON = await ctx.stub.getState(parcelId);
        if (!parcelJSON || parcelJSON.length === 0) {
            throw new Error(`Parcel ${parcelId} does not exist`);
        }

        const parcel = JSON.parse(parcelJSON.toString());

        // Check if parcel is destroyed
        if (parcel.status === ParcelStatus.DESTROYED) {
            throw new Error(`Cannot transport parcel ${parcelId}: parcel is destroyed`);
        }

        // Verify user exists
        const userJSON = await ctx.stub.getState(updatedBy);
        if (!userJSON || userJSON.length === 0) {
            throw new Error(`User ${updatedBy} does not exist`);
        }

        const previousAddress = parcel.currentAddress;
        parcel.currentAddress = newAddress;
        parcel.updatedAt = new Date().toISOString();

        // Add to history
        parcel.history.push({
            action: 'TRANSPORTED',
            fromAddress: previousAddress,
            toAddress: newAddress,
            status: parcel.status,
            timestamp: new Date().toISOString(),
            updatedBy: updatedBy
        });

        // Check if parcel has reached final destination
        const isAtDestination = newAddress.toLowerCase().includes(parcel.destination.toLowerCase()) ||
                               parcel.destination.toLowerCase().includes(newAddress.toLowerCase()) ||
                               newAddress === parcel.destination;

        if (isAtDestination) {
            // Emit Distribution event
            const distributionEvent = {
                eventType: 'Distribution',
                parcelId: parcelId,
                destination: parcel.destination,
                deliveredAt: new Date().toISOString(),
                deliveredBy: updatedBy
            };
            
            ctx.stub.setEvent('Distribution', Buffer.from(JSON.stringify(distributionEvent)));
            
            parcel.history.push({
                action: 'DELIVERED',
                address: newAddress,
                status: parcel.status,
                timestamp: new Date().toISOString(),
                updatedBy: updatedBy
            });
            
            console.info(`Distribution event emitted for parcel ${parcelId}`);
        }

        await ctx.stub.putState(parcelId, Buffer.from(JSON.stringify(parcel)));
        
        return JSON.stringify(parcel);
    }

    /**
     * Change parcel status
     * Status can only go one way: Good -> Damaged -> Destroyed
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID
     * @param {string} newStatus - New status (Good, Damaged, Destroyed)
     * @param {string} updatedBy - User ID making the change
     * @param {string} reason - Reason for status change
     */
    async changeStatus(ctx, parcelId, newStatus, updatedBy, reason) {
        console.info(`============= Changing Status of Parcel ${parcelId} =============`);

        // Validate new status
        if (!Object.values(ParcelStatus).includes(newStatus)) {
            throw new Error(`Invalid status: ${newStatus}. Valid statuses are: ${Object.values(ParcelStatus).join(', ')}`);
        }

        // Get existing parcel
        const parcelJSON = await ctx.stub.getState(parcelId);
        if (!parcelJSON || parcelJSON.length === 0) {
            throw new Error(`Parcel ${parcelId} does not exist`);
        }

        const parcel = JSON.parse(parcelJSON.toString());

        // Verify user exists
        const userJSON = await ctx.stub.getState(updatedBy);
        if (!userJSON || userJSON.length === 0) {
            throw new Error(`User ${updatedBy} does not exist`);
        }

        // Get current and new status indices
        const currentStatusIndex = STATUS_ORDER.indexOf(parcel.status);
        const newStatusIndex = STATUS_ORDER.indexOf(newStatus);

        // Validate status transition (can only go forward or stay same)
        if (newStatusIndex < currentStatusIndex) {
            throw new Error(
                `Invalid status transition: cannot change from ${parcel.status} to ${newStatus}. ` +
                `Status can only progress: Good -> Damaged -> Destroyed`
            );
        }

        // If same status, no change needed
        if (newStatusIndex === currentStatusIndex) {
            console.info(`Parcel ${parcelId} is already ${newStatus}`);
            return JSON.stringify(parcel);
        }

        const previousStatus = parcel.status;
        parcel.status = newStatus;
        parcel.updatedAt = new Date().toISOString();

        // Add to history
        parcel.history.push({
            action: 'STATUS_CHANGED',
            fromStatus: previousStatus,
            toStatus: newStatus,
            reason: reason || 'No reason provided',
            timestamp: new Date().toISOString(),
            updatedBy: updatedBy
        });

        await ctx.stub.putState(parcelId, Buffer.from(JSON.stringify(parcel)));
        
        console.info(`Parcel ${parcelId} status changed from ${previousStatus} to ${newStatus}`);
        
        return JSON.stringify(parcel);
    }

    /**
     * Get all parcels
     * @param {Context} ctx - Transaction context
     */
    async getAllParcels(ctx) {
        const allResults = [];
        const iterator = await ctx.stub.getStateByRange('', '');
        
        let result = await iterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            let record;
            try {
                record = JSON.parse(strValue);
                if (record.docType === 'parcel') {
                    allResults.push(record);
                }
            } catch (err) {
                console.log(err);
            }
            result = await iterator.next();
        }
        await iterator.close();
        
        return JSON.stringify(allResults);
    }

    /**
     * Get all users
     * @param {Context} ctx - Transaction context
     */
    async getAllUsers(ctx) {
        const allResults = [];
        const iterator = await ctx.stub.getStateByRange('', '');
        
        let result = await iterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            let record;
            try {
                record = JSON.parse(strValue);
                if (record.docType === 'user') {
                    allResults.push(record);
                }
            } catch (err) {
                console.log(err);
            }
            result = await iterator.next();
        }
        await iterator.close();
        
        return JSON.stringify(allResults);
    }

    /**
     * Get parcel history
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID
     */
    async getParcelHistory(ctx, parcelId) {
        const parcelJSON = await ctx.stub.getState(parcelId);
        if (!parcelJSON || parcelJSON.length === 0) {
            throw new Error(`Parcel ${parcelId} does not exist`);
        }

        const parcel = JSON.parse(parcelJSON.toString());
        return JSON.stringify({
            parcelId: parcel.id,
            currentStatus: parcel.status,
            currentAddress: parcel.currentAddress,
            destination: parcel.destination,
            history: parcel.history
        });
    }

    /**
     * Query parcels by status
     * @param {Context} ctx - Transaction context
     * @param {string} status - Status to filter by
     */
    async queryParcelsByStatus(ctx, status) {
        const queryString = {
            selector: {
                docType: 'parcel',
                status: status
            }
        };
        
        return await this.queryWithSelector(ctx, JSON.stringify(queryString));
    }

    /**
     * Query parcels by destination
     * @param {Context} ctx - Transaction context
     * @param {string} destination - Destination to filter by
     */
    async queryParcelsByDestination(ctx, destination) {
        const queryString = {
            selector: {
                docType: 'parcel',
                destination: destination
            }
        };
        
        return await this.queryWithSelector(ctx, JSON.stringify(queryString));
    }

    /**
     * Helper function to execute rich queries
     * @param {Context} ctx - Transaction context
     * @param {string} queryString - CouchDB selector query
     */
    async queryWithSelector(ctx, queryString) {
        const resultsIterator = await ctx.stub.getQueryResult(queryString);
        const results = [];
        
        let result = await resultsIterator.next();
        while (!result.done) {
            const strValue = Buffer.from(result.value.value.toString()).toString('utf8');
            try {
                results.push(JSON.parse(strValue));
            } catch (err) {
                console.log(err);
            }
            result = await resultsIterator.next();
        }
        await resultsIterator.close();
        
        return JSON.stringify(results);
    }

    /**
     * Check if a parcel exists
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID to check
     */
    async parcelExists(ctx, parcelId) {
        const parcelJSON = await ctx.stub.getState(parcelId);
        return parcelJSON && parcelJSON.length > 0;
    }

    /**
     * Delete a parcel (admin only)
     * @param {Context} ctx - Transaction context
     * @param {string} parcelId - Parcel ID to delete
     */
    async deleteParcel(ctx, parcelId) {
        const exists = await this.parcelExists(ctx, parcelId);
        if (!exists) {
            throw new Error(`Parcel ${parcelId} does not exist`);
        }
        await ctx.stub.deleteState(parcelId);
    }
}

module.exports = ParcelContract;
