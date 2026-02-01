#!/usr/bin/env node

/*
 * Postal Services CLI
 * Command Line Interface for interacting with the Postal Parcel Tracking Network
 */

'use strict';

const { Command } = require('commander');
const chalk = require('chalk');
const inquirer = require('inquirer');
const { v4: uuidv4 } = require('uuid');

const { connect, disconnect } = require('./lib/network');
const { 
    createUser, 
    getUser, 
    getAllUsers 
} = require('./lib/userOperations');
const { 
    createParcel, 
    getParcel, 
    getAllParcels,
    transportParcel,
    changeParcelStatus,
    getParcelHistory
} = require('./lib/parcelOperations');

const program = new Command();

// ============================================================================
// CLI Configuration
// ============================================================================

program
    .name('postal-cli')
    .description('CLI for Postal Services Hyperledger Fabric Network')
    .version('1.0.0');

// ============================================================================
// Create User Command
// ============================================================================

program
    .command('create-user')
    .description('Create a new postal employee user')
    .option('-i, --id <id>', 'User ID')
    .option('-n, --name <name>', 'User full name')
    .option('-r, --role <role>', 'User role (employee, admin)')
    .option('-l, --location <location>', 'User assigned location')
    .action(async (options) => {
        try {
            let { id, name, role, location } = options;

            // Interactive mode if options not provided
            if (!id || !name || !role || !location) {
                const answers = await inquirer.prompt([
                    {
                        type: 'input',
                        name: 'id',
                        message: 'Enter user ID:',
                        default: `USER-${uuidv4().substring(0, 8)}`,
                        when: !id
                    },
                    {
                        type: 'input',
                        name: 'name',
                        message: 'Enter user full name:',
                        when: !name
                    },
                    {
                        type: 'list',
                        name: 'role',
                        message: 'Select user role:',
                        choices: ['employee', 'admin'],
                        when: !role
                    },
                    {
                        type: 'list',
                        name: 'location',
                        message: 'Select user location:',
                        choices: ['Nairobi', 'Atlanta', 'Singapore'],
                        when: !location
                    }
                ]);

                id = id || answers.id;
                name = name || answers.name;
                role = role || answers.role;
                location = location || answers.location;
            }

            console.log(chalk.blue('\n📝 Creating user...'));
            
            const gateway = await connect();
            const result = await createUser(gateway, id, name, role, location);
            await disconnect(gateway);

            console.log(chalk.green('\n✅ User created successfully!'));
            console.log(chalk.white('\nUser Details:'));
            console.log(JSON.stringify(JSON.parse(result), null, 2));

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// Create Parcel Command
// ============================================================================

program
    .command('create-parcel')
    .description('Create a new parcel')
    .option('-i, --id <id>', 'Parcel ID')
    .option('-d, --destination <destination>', 'Final destination')
    .option('-a, --address <address>', 'Current address')
    .option('-u, --user <userId>', 'Creator user ID')
    .action(async (options) => {
        try {
            let { id, destination, address, user } = options;

            // Interactive mode if options not provided
            if (!id || !destination || !address || !user) {
                const answers = await inquirer.prompt([
                    {
                        type: 'input',
                        name: 'id',
                        message: 'Enter parcel ID:',
                        default: `PARCEL-${uuidv4().substring(0, 8)}`,
                        when: !id
                    },
                    {
                        type: 'input',
                        name: 'destination',
                        message: 'Enter final destination:',
                        when: !destination
                    },
                    {
                        type: 'input',
                        name: 'address',
                        message: 'Enter current address:',
                        when: !address
                    },
                    {
                        type: 'input',
                        name: 'user',
                        message: 'Enter creator user ID:',
                        when: !user
                    }
                ]);

                id = id || answers.id;
                destination = destination || answers.destination;
                address = address || answers.address;
                user = user || answers.user;
            }

            console.log(chalk.blue('\n📦 Creating parcel...'));
            
            const gateway = await connect();
            const result = await createParcel(gateway, id, destination, address, user);
            await disconnect(gateway);

            console.log(chalk.green('\n✅ Parcel created successfully!'));
            console.log(chalk.white('\nParcel Details:'));
            console.log(JSON.stringify(JSON.parse(result), null, 2));

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// Transport Command
// ============================================================================

program
    .command('transport')
    .description('Transport a parcel to a new address')
    .option('-i, --id <parcelId>', 'Parcel ID')
    .option('-a, --address <newAddress>', 'New address')
    .option('-u, --user <userId>', 'User ID performing transport')
    .action(async (options) => {
        try {
            let { id, address, user } = options;

            // Interactive mode if options not provided
            if (!id || !address || !user) {
                const answers = await inquirer.prompt([
                    {
                        type: 'input',
                        name: 'id',
                        message: 'Enter parcel ID:',
                        when: !id
                    },
                    {
                        type: 'input',
                        name: 'address',
                        message: 'Enter new address:',
                        when: !address
                    },
                    {
                        type: 'input',
                        name: 'user',
                        message: 'Enter your user ID:',
                        when: !user
                    }
                ]);

                id = id || answers.id;
                address = address || answers.address;
                user = user || answers.user;
            }

            console.log(chalk.blue('\n🚚 Transporting parcel...'));
            
            const gateway = await connect();
            const result = await transportParcel(gateway, id, address, user);
            await disconnect(gateway);

            console.log(chalk.green('\n✅ Parcel transported successfully!'));
            console.log(chalk.white('\nUpdated Parcel:'));
            console.log(JSON.stringify(JSON.parse(result), null, 2));

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// Change Status Command
// ============================================================================

program
    .command('change-status')
    .description('Change the status of a parcel (Good -> Damaged -> Destroyed)')
    .option('-i, --id <parcelId>', 'Parcel ID')
    .option('-s, --status <status>', 'New status (Good, Damaged, Destroyed)')
    .option('-u, --user <userId>', 'User ID making the change')
    .option('-r, --reason <reason>', 'Reason for status change')
    .action(async (options) => {
        try {
            let { id, status, user, reason } = options;

            // Interactive mode if options not provided
            if (!id || !status || !user) {
                const answers = await inquirer.prompt([
                    {
                        type: 'input',
                        name: 'id',
                        message: 'Enter parcel ID:',
                        when: !id
                    },
                    {
                        type: 'list',
                        name: 'status',
                        message: 'Select new status:',
                        choices: ['Good', 'Damaged', 'Destroyed'],
                        when: !status
                    },
                    {
                        type: 'input',
                        name: 'user',
                        message: 'Enter your user ID:',
                        when: !user
                    },
                    {
                        type: 'input',
                        name: 'reason',
                        message: 'Enter reason for status change:',
                        default: 'Manual status update',
                        when: !reason
                    }
                ]);

                id = id || answers.id;
                status = status || answers.status;
                user = user || answers.user;
                reason = reason || answers.reason || 'Manual status update';
            }

            console.log(chalk.blue('\n🔄 Changing parcel status...'));
            
            const gateway = await connect();
            const result = await changeParcelStatus(gateway, id, status, user, reason);
            await disconnect(gateway);

            console.log(chalk.green('\n✅ Status changed successfully!'));
            console.log(chalk.white('\nUpdated Parcel:'));
            console.log(JSON.stringify(JSON.parse(result), null, 2));

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// Get Parcel Command
// ============================================================================

program
    .command('get-parcel')
    .description('Get parcel details by ID')
    .argument('<parcelId>', 'Parcel ID')
    .action(async (parcelId) => {
        try {
            console.log(chalk.blue('\n🔍 Fetching parcel details...'));
            
            const gateway = await connect();
            const result = await getParcel(gateway, parcelId);
            await disconnect(gateway);

            console.log(chalk.white('\nParcel Details:'));
            console.log(JSON.stringify(JSON.parse(result), null, 2));

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// List Parcels Command
// ============================================================================

program
    .command('list-parcels')
    .description('List all parcels')
    .action(async () => {
        try {
            console.log(chalk.blue('\n📋 Fetching all parcels...'));
            
            const gateway = await connect();
            const result = await getAllParcels(gateway);
            await disconnect(gateway);

            const parcels = JSON.parse(result);
            
            if (parcels.length === 0) {
                console.log(chalk.yellow('\nNo parcels found.'));
            } else {
                console.log(chalk.white(`\nFound ${parcels.length} parcel(s):\n`));
                
                parcels.forEach((parcel, index) => {
                    const statusColor = parcel.status === 'Good' ? 'green' : 
                                       parcel.status === 'Damaged' ? 'yellow' : 'red';
                    
                    console.log(chalk.white(`${index + 1}. ${parcel.id}`));
                    console.log(`   Destination: ${parcel.destination}`);
                    console.log(`   Current Address: ${parcel.currentAddress}`);
                    console.log(`   Status: ${chalk[statusColor](parcel.status)}`);
                    console.log('');
                });
            }

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// List Users Command
// ============================================================================

program
    .command('list-users')
    .description('List all users')
    .action(async () => {
        try {
            console.log(chalk.blue('\n👥 Fetching all users...'));
            
            const gateway = await connect();
            const result = await getAllUsers(gateway);
            await disconnect(gateway);

            const users = JSON.parse(result);
            
            if (users.length === 0) {
                console.log(chalk.yellow('\nNo users found.'));
            } else {
                console.log(chalk.white(`\nFound ${users.length} user(s):\n`));
                
                users.forEach((user, index) => {
                    console.log(chalk.white(`${index + 1}. ${user.id}`));
                    console.log(`   Name: ${user.name}`);
                    console.log(`   Role: ${user.role}`);
                    console.log(`   Location: ${user.location}`);
                    console.log('');
                });
            }

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// ============================================================================
// Parcel History Command
// ============================================================================

program
    .command('history')
    .description('Get parcel tracking history')
    .argument('<parcelId>', 'Parcel ID')
    .action(async (parcelId) => {
        try {
            console.log(chalk.blue('\n📜 Fetching parcel history...'));
            
            const gateway = await connect();
            const result = await getParcelHistory(gateway, parcelId);
            await disconnect(gateway);

            const history = JSON.parse(result);
            
            console.log(chalk.white('\nParcel Tracking History:'));
            console.log(chalk.white(`ID: ${history.parcelId}`));
            console.log(chalk.white(`Current Status: ${history.currentStatus}`));
            console.log(chalk.white(`Current Address: ${history.currentAddress}`));
            console.log(chalk.white(`Destination: ${history.destination}`));
            console.log(chalk.white('\nHistory:'));
            
            history.history.forEach((entry, index) => {
                console.log(chalk.gray(`\n[${index + 1}] ${entry.timestamp}`));
                console.log(`    Action: ${entry.action}`);
                if (entry.fromAddress) console.log(`    From: ${entry.fromAddress}`);
                if (entry.toAddress) console.log(`    To: ${entry.toAddress}`);
                if (entry.fromStatus) console.log(`    Previous Status: ${entry.fromStatus}`);
                if (entry.toStatus) console.log(`    New Status: ${entry.toStatus}`);
                if (entry.reason) console.log(`    Reason: ${entry.reason}`);
                console.log(`    Updated By: ${entry.updatedBy}`);
            });

        } catch (error) {
            console.error(chalk.red(`\n❌ Error: ${error.message}`));
            process.exit(1);
        }
    });

// Parse arguments
program.parse(process.argv);

// Show help if no command provided
if (!process.argv.slice(2).length) {
    console.log(chalk.blue('\n📮 Postal Services CLI'));
    console.log(chalk.gray('Hyperledger Fabric Parcel Tracking Network\n'));
    program.outputHelp();
}
