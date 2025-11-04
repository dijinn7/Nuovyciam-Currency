// Load environment variables from .env file (for sensitive info)
require('dotenv').config();

// Import the necessary libraries
const express = require('express'); // For creating the web server
const { ethers } = require('ethers'); // For interacting with the Ethereum blockchain
const cors = require('cors'); // For handling cross-origin requests from your game

// --- 1. Blockchain Configuration ---
// Get sensitive information from your .env file
const privateKey = process.env.PRIVATE_KEY; // The private key of your game's treasury wallet
const alchemyApiKey = process.env.ALCHEMY_API_KEY_SEPOLIA; // Your Alchemy API key for the Sepolia testnet
const tyroTokenAddress = process.env.TYRO_TOKEN_ADDRESS; // The address where your TyroToken contract is deployed

// Load your TyroToken's ABI (Application Binary Interface)
// This file tells ethers.js how to talk to your smart contract.
// Make sure you've copied TyroToken.json to ./abi/TyroToken.json
const TyroTokenABI = require('./abi/TyroToken.json').abi;

// Set up the blockchain provider (how we connect to the Ethereum network)
// We're using Alchemy's Sepolia URL for this example.
const provider = new ethers.JsonRpcProvider(`https://eth-sepolia.g.alchemy.com/v2/${alchemyApiKey}`);

// Set up the wallet that will sign transactions (your game's treasury wallet)
// This wallet needs to be funded with some test ETH on Sepolia.
const wallet = new ethers.Wallet(privateKey, provider);

// Create a contract instance. This is how your server interacts with your TyroToken contract.
// We connect it to the 'wallet' so transactions can be signed and sent by the treasury.
const tyroTokenContract = new ethers.Contract(tyroTokenAddress, TyroTokenABI, wallet);

// --- 2. Express App Configuration ---
// Initialize the Express web server application
const app = express();
// Define the port your server will listen on (default to 3000 if not set in .env)
const PORT = process.env.PORT || 3000;

// Enable CORS for all routes. This is crucial for your game to make requests to this server.
app.use(cors());
// Enable parsing of JSON request bodies. This allows your server to read JSON data sent by your game.
app.use(express.json());

// --- 3. API Endpoints (What your game can ask the server to do) ---

// Endpoint 1: GET /api/player/:address
// This allows your game to get a player's Tyro balance and tier.
// It's a "READ" operation, so it doesn't cost gas.
app.get('/api/player/:address', async (req, res) => {
    const playerAddress = req.params.address; // Get the player's wallet address from the URL
    try {
        // Call the balanceOf function on your smart contract
        const balance = await tyroTokenContract.balanceOf(playerAddress);
        // Call the getTier function on your smart contract
        const tier = await tyroTokenContract.getTier(playerAddress);

        // Send the data back to your game as a JSON response
        res.json({
            address: playerAddress,
            // Convert balance from smallest units (wei) to readable Tyro units (e.g., 18 decimals)
            balance: ethers.utils.formatUnits(balance, 18),
            tier: tier
        });
    } catch (error) {
        console.error("Error fetching player data:", error);
        // Send an error response if something goes wrong
        res.status(500).json({ error: "Failed to fetch player data" });
    }
});

// Endpoint 2: POST /api/mint
// This allows your game (via its backend) to mint new Tyro tokens for players (e.g., for quest rewards).
// This is a "WRITE" operation and costs gas. Only callable by the contract owner (your treasury wallet).
app.post('/api/mint', async (req, res) => {
    const { toAddress, amount } = req.body; // Get the recipient address and amount from the game's request body
    // Basic validation
    if (!toAddress || !amount || isNaN(amount)) {
        return res.status(400).json({ error: "Missing toAddress or invalid amount" });
    }

    try {
        // Convert the human-readable amount to the smallest unit (with 18 decimals)
        const amountInWei = ethers.utils.parseUnits(String(amount), 18);
        console.log(`Attempting to mint ${amount} TYRO to ${toAddress}`);

        // Call the mint function on your smart contract using the treasury wallet
        const tx = await tyroTokenContract.mint(toAddress, amountInWei);
        await tx.wait(); // Wait for the transaction to be confirmed on the blockchain

        console.log(`Mint successful! Transaction hash: ${tx.hash}`);
        // Send a success response back to the game
        res.status(200).json({
            message: "Tyro minted successfully",
            txHash: tx.hash
        });
    } catch (error) {
        console.error("Error minting Tyro:", error);
        // Send an error response
        res.status(500).json({ error: "Failed to mint Tyro" });
    }
});

// Endpoint 3: POST /api/burn
// This allows your game (via its backend) to burn Tyro tokens (e.g., for in-game purchases).
// This is a "WRITE" operation and costs gas. Only callable by the contract owner.
app.post('/api/burn', async (req, res) => {
    const { fromAddress, amount } = req.body; // Get the address to burn from and amount
    // Basic validation
    if (!fromAddress || !amount || isNaN(amount)) {
        return res.status(400).json({ error: "Missing fromAddress or invalid amount" });
    }

    try {
        const amountInWei = ethers.utils.parseUnits(String(amount), 18);
        console.log(`Attempting to burn ${amount} TYRO from ${fromAddress}`);

        // Call the burn function on your smart contract using the treasury wallet
        const tx = await tyroTokenContract.burn(fromAddress, amountInWei);
        await tx.wait(); // Wait for the transaction to be confirmed

        console.log(`Burn successful! Transaction hash: ${tx.hash}`);
        // Send a success response back to the game
        res.status(200).json({
            message: "Tyro burned successfully",
            txHash: tx.hash
        });
    } catch (error) {
        console.error("Error burning Tyro:", error);
        // Send an error response
        res.status(500).json({ error: "Failed to burn Tyro" });
    }
});

// --- 4. Start the Server ---
// Make the Express app listen for incoming requests on the specified port.
app.listen(PORT, () => {
    console.log(`Backend server running on port ${PORT}`);
    console.log(`TyroToken Contract Address: ${tyroTokenAddress}`);
});