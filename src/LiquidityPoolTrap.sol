// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITrap} from "drosera-contracts/interfaces/ITrap.sol";
import {IERC20} from "./interfaces/IERC20.sol";

/// @title Liquidity Pool Anomaly Trap
/// @notice This trap monitors the reserves of a specific liquidity pool.
/// It is designed to detect sudden, large changes in token balances, which
/// are indicative of a price manipulation attack (e.g., via flash loan).
contract LiquidityPoolTrap is ITrap {
    address public immutable poolAddress;
    IERC20 public immutable token0;
    IERC20 public immutable token1;

    // The threshold for a significant change in reserves (e.g., 30%).
    // If a swap drains more than this percentage of a token's reserve, the trap triggers.
    uint256 public constant RESERVE_CHANGE_THRESHOLD_PERCENT = 30;

    constructor(address _poolAddress, address _token0, address _token1) {
        poolAddress = _poolAddress;
        token0 = IERC20(_token0);
        token1 = IERC20(_token1);
    }

    /// @notice Collects the current reserve balances of the monitored liquidity pool.
    /// This function is called by a Drosera keeper node.
    /// @return abi-encoded tuple of (uint256 reserve0, uint256 reserve1).
    function collect() external view override returns (bytes memory) {
        uint256 reserve0 = token0.balanceOf(poolAddress);
        uint256 reserve1 = token1.balanceOf(poolAddress);
        return abi.encode(reserve0, reserve1);
    }

    /// @notice Determines if a response should be triggered based on collected data.
    /// @param data An array of bytes, each element containing data from a `collect` call.
    /// @return A boolean indicating whether to respond, and the response data.
    function shouldRespond(bytes[] calldata data) external pure override returns (bool, bytes memory) {
        // data[0] is newest, data[data.length - 1] is oldest.
        // We need at least two snapshots to compare the change.
        if (data.length < 2) {
            return (false, bytes(""));
        }

        (uint256 reserve0_new, uint256 reserve1_new) = abi.decode(data[0], (uint256, uint256));
        (uint256 reserve0_prev, uint256 reserve1_prev) = abi.decode(data[1], (uint256, uint256));

        // Division-by-zero guard. If a reserve was 0, it's a new pool or drained.
        // A large deposit would not trigger this, but a full drain would.
        if (reserve0_prev == 0 || reserve1_prev == 0) {
            return (false, bytes(""));
        }

        // Calculate the absolute difference in reserves
        uint256 reserve0_diff = reserve0_new > reserve0_prev ? reserve0_new - reserve0_prev : reserve0_prev - reserve0_new;
        uint256 reserve1_diff = reserve1_new > reserve1_prev ? reserve1_new - reserve1_prev : reserve1_prev - reserve1_new;

        // Check if the change in either reserve exceeds the threshold percentage
        // This detects a large drain of one asset, typical in price manipulation.
        bool triggered = (reserve0_diff * 100 / reserve0_prev > RESERVE_CHANGE_THRESHOLD_PERCENT) ||
                         (reserve1_diff * 100 / reserve1_prev > RESERVE_CHANGE_THRESHOLD_PERCENT);

        if (triggered) {
            // The response function `triggerCooldown()` takes no arguments,
            // so we return empty bytes.
            return (true, bytes(""));
        }

        return (false, bytes(""));
    }
}
