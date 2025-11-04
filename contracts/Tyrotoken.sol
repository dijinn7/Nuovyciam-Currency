// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

/**
 * @title TyroToken
 * @dev ERC-20 token designed for in-game currency with a tiered system based on token holdings.
 * Tiers: Copper (Base), Silver, Gold, Diamond, Purple Platinum.
 * The monetary value ($0.01 = 13420 TYR) and inter-tier conversion rates are
 * for in-game balance and external representation, not enforced directly on-chain.
 */
contract TyroToken is ERC20, Ownable {

    // Tier thresholds in Tyro tokens (smallest units, 10^18 decimals)
    // Based on: 100c=1silv, 1000silv=1gol, 10,000gol=1Dia, 1,000,000Dia=1PPL
    // Assuming 1 Tyro (TYR) token in contract = 1 Copper (c) in game for simplicity.
    // Adjust (10 ** 18) if your token uses a different number of decimals.
    uint256 public constant COPPER_THRESHOLD = 0; // Everyone starts at Copper

    // 1 Silver = 100 Copper
    uint256 public constant SILVER_THRESHOLD = 100 * (10 ** 18); // 100 Tyro tokens

    // 1 Gold = 1000 Silver = 1000 * 100 Copper = 100,000 Copper
    uint256 public constant GOLD_THRESHOLD = 100_000 * (10 ** 18); // 100,000 Tyro tokens

    // 1 Diamond = 10,000 Gold = 10,000 * 100,000 Copper = 1,000,000,000 Copper
    uint256 public constant DIAMOND_THRESHOLD = 1_000_000_000 * (10 ** 18); // 1,000,000,000 Tyro tokens

    // 1 Purple Platinum = 1,000,000 Diamond = 1,000,000 * 1,000,000,000 Copper = 1,000,000,000,000,000 Copper
    uint256 public constant PURPLE_PLATINUM_THRESHOLD = 1_000_000_000_000_000 * (10 ** 18); // 1,000,000,000,000,000 Tyro tokens

    // Event to signal when a user's tier has potentially changed (for off-chain listeners)
    event TierUpdated(address indexed user, string newTier);

    // Constructor to initialize the token with a name, symbol, and initial supply
    constructor(uint256 initialSupply) ERC20("Tyro", "TYRO") Ownable(msg.sender) {
        // Mint the initial supply to the contract deployer (often the game's treasury address)
        _mint(msg.sender, initialSupply);
    }

    /**
     * @dev Returns the tier of a given address based on their Tyro token balance.
     * This function is `view` as it doesn't modify the blockchain state, only reads it.
     * @param _address The address to query the tier for.
     * @return The tier of the address as a string (e.g., "Copper", "Silver", "Gold").
     */
    function getTier(address _address) public view returns (string memory) {
        uint256 balance = balanceOf(_address);

        if (balance >= PURPLE_PLATINUM_THRESHOLD) {
            return "Purple Platinum";
        } else if (balance >= DIAMOND_THRESHOLD) {
            return "Diamond";
        } else if (balance >= GOLD_THRESHOLD) {
            return "Gold";
        } else if (balance >= SILVER_THRESHOLD) {
            return "Silver";
        } else { // Balance is less than Silver threshold, so it's Copper (since COPPER_THRESHOLD is 0)
            return "Copper";
        }
    }

    // Optional: Functions for minting/burning tokens by the game's owner or specific roles
    // This allows the game to create new Tyro or remove it from circulation.

    /**
     * @dev Mints new Tyro tokens to a specified address. Only callable by the contract owner.
     * This is crucial for an in-game economy to distribute rewards, initial currency, etc.
     * @param to The address to mint tokens to.
     * @param amount The amount of tokens to mint.
     */
    function mint(address to, uint256 amount) public onlyOwner {
        _mint(to, amount);
        // Emit event for potential tier change. Note: getTier(to) is a view call here, safe.
        emit TierUpdated(to, getTier(to));
    }

    /**
     * @dev Burns Tyro tokens from a specified address. Only callable by the contract owner.
     * Useful for removing currency from circulation (e.g., for in-game purchases that burn currency).
     * @param from The address to burn tokens from.
     * @param amount The amount of tokens to burn.
     */
    function burn(address from, uint256 amount) public onlyOwner {
        _burn(from, amount);
        // Emit event for potential tier change. Note: getTier(from) is a view call here, safe.
        emit TierUpdated(from, getTier(from));
    }

    /**
     * @dev Overrides the standard ERC20 _transfer function to emit TierUpdated event.
     * This helps off-chain systems react to tier changes after any token transfer.
     * The ERC20._transfer function in OpenZeppelin Contracts v4.x and v5.x is marked as `internal virtual`.
     * If you are still seeing "non-virtual function" error after this update,
     * it might indicate an older OpenZeppelin version or a Hardhat cache issue.
     * @param from The address tokens are transferred from.
     * @param to The address tokens are transferred to.
     * @param amount The amount of tokens to transfer.
     */
    function _transfer(address from, address to, uint256 amount) internal override {
        super._transfer(from, to, amount);
        // Emit events for both sender and receiver as their tiers might change
        emit TierUpdated(from, getTier(from));
        emit TierUpdated(to, getTier(to));
    }
}