/*
 * Parcel Chaincode - Index
 * Entry point for the postal parcel tracking chaincode
 */

'use strict';

const ParcelContract = require('./lib/parcelContract');

module.exports.ParcelContract = ParcelContract;
module.exports.contracts = [ParcelContract];
