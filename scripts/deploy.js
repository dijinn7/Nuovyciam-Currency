// We import the 'ethers' library from Hardhat. This is a powerful library
// for interacting with Ethereum blockchains.
const { ethers } = require("hardhat"); // This line is correct

// This is the main function that Hardhat will run when you deploy your contract.
async function main() {
    // --- 1. Define Initial Supply ---
    // We need to tell our TyroToken contract how much initial supply to create.
    // Remember that ERC-20 tokens typically have 18 decimal places.
    // So, if you want to mint 1,000,000 (one million) readable Tyro tokens,
    // you need to multiply that by 10^18.
    // ethers.parseUnits handles this conversion for us. (Note: NO .utils here for newer ethers.js versions)
    const initialSupply = ethers.parseUnits("1000000", 18); // CORRECTED LINE

    console.log("------------------------------------------");
    console.log("Starting TyroToken deployment...");
    console.log("Initial supply to be minted:", ethers.formatUnits(initialSupply, 18), "TYRO"); // CORRECTED LINE
    console.log("------------------------------------------");

    // --- 2. Get the ContractFactory ---
    // A ContractFactory is an abstraction used to deploy new smart contracts.
    // 'TyroToken' here must match the name of your contract exactly.
    const TyroToken = await ethers.getContractFactory("TyroToken");

    // --- 3. Deploy the Contract ---
    // We call 'deploy()' on the ContractFactory.
    // We pass 'initialSupply' as an argument because our TyroToken constructor
    // expects an 'initialSupply' parameter.
    const tyroToken = await TyroToken.deploy(initialSupply);

    // Wait for the contract to be deployed and confirmed on the blockchain.
    // This line is crucial; it pauses execution until the deployment transaction is mined.
    await tyroToken.waitForDeployment(); // Updated for ethers v6 / Hardhat v2.x

    // --- 4. Log Deployment Information ---
    console.log("==========================================");
    console.log("TyroToken deployed successfully!");
    // For Hardhat v2.x with ethers v6, the address is directly on the instance
    console.log("Contract deployed to address:", tyroToken.target); // UPDATED: .address is now .target
    console.log("==========================================");

    // --- 5. Optional: Verify Deployment ---
    // We can call some functions on the deployed contract to verify it's working.
    // Get the address of the deployer (which is the first account in Hardhat's default list)
    const [deployer] = await ethers.getSigners();
    console.log("\nVerifying deployed contract data...");
    console.log("Deployer's address:", deployer.address);

    // Check the total supply of the token
    const totalSupply = await tyroToken.totalSupply();
    console.log("Total supply minted:", ethers.formatUnits(totalSupply, 18), "TYRO"); // CORRECTED LINE

    // Check the deployer's balance (who should have received the initial supply)
    const deployerBalance = await tyroToken.balanceOf(deployer.address);
    console.log("Deployer's balance:", ethers.formatUnits(deployerBalance, 18), "TYRO"); // CORRECTED LINE

    // Check the deployer's tier using the getTier function
    const deployerTier = await tyroToken.getTier(deployer.address);
    console.log("Deployer's tier:", deployerTier);
    console.log("------------------------------------------");
}

// --- Error Handling ---
// This is standard Node.js/Hardhat boilerplate to handle any errors during deployment.
main()
    .then(() => process.exit(0)) // Exit with success code
    .catch((error) => {
        console.error(error); // Log the error
        process.exit(1); // Exit with error code
    });