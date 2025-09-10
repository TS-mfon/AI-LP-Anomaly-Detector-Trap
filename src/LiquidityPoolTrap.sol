// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ITrap} from "drosera-contracts/interfaces/ITrap.sol";
import {IERC20} from "./interfaces/IERC20.sol";

/// @title Liquidity Pool Anomaly Trap
/// @notice This trap monitors the reserves of a specific liquidity pool.
/// It is designed to detect sudden, large changes in token balances, which
/// are indicative of a price manipulation attack (e.g., via flash loan).
contract LiquidityPoolTrap is ITrap {
    // Hardcoded address of the LiquidityPool contract to monitor.
    // This address is fixed before deployment and cannot be changed.
    address public constant POOL_ADDRESS = 0xF62849F9A0B5Bf2913b396098F7c7019b51A820a;

    // Hardcoded addresses of the tokens within the pool.
    IERC20 public constant TOKEN_0 = IERC20(0x5615dEB798BB3E4dFa0139dFa1b3D433Cc23b72f);
    IERC20 public constant TOKEN_1 = IERC20(0x2e234DAe75C793f67A35089C9d99245E1C58470b);

    // The threshold for a significant change in reserves (e.g., 30%).
    // If a swap drains more than this percentage of a token's reserve, the trap triggers.
    uint256 public constant RESERVE_CHANGE_THRESHOLD_PERCENT = 30;

    /// @notice Collects the current reserve balances of the monitored liquidity pool.
    /// This function is called by a Drosera keeper node.
    /// @return abi-encoded tuple of (uint256 reserve0, uint256 reserve1).
    function collect() external view override returns (bytes memory) {
        uint256 reserve0 = TOKEN_0.balanceOf(POOL_ADDRESS);
        uint256 reserve1 = TOKEN_1.balanceOf(POOL_ADDRESS);
        return abi.encode(reserve0, reserve1);
    }

    /// @notice Determines if a response should be triggered based on collected data.
    /// @param data An array of bytes, each element containing data from a `collect` call.
    /// @return A boolean indicating whether to respond, and the response data.
    function shouldRespond(bytes[] calldata data) external pure override returns (bool, bytes memory) {
        if (data.length < 2) {
            return (false, "");
        }

        (uint256 reserve0_old, uint256 reserve1_old) = abi.decode(data[0], (uint256, uint256));
        (uint256 reserve0_new, uint256 reserve1_new) = abi.decode(data[data.length - 1], (uint256, uint256));

        // Calculate the absolute difference in reserves
        uint256 reserve0_diff = reserve0_new > reserve0_old ? reserve0_new - reserve0_old : reserve0_old - reserve0_new;
        uint256 reserve1_diff = reserve1_new > reserve1_old ? reserve1_new - reserve1_old : reserve1_old - reserve1_new;

        // Check if the change in either reserve exceeds the threshold percentage
        // This detects a large drain of one asset, typical in price manipulation.
        bool triggered = (reserve0_diff * 100 / reserve0_old > RESERVE_CHANGE_THRESHOLD_PERCENT) ||
                         (reserve1_diff * 100 / reserve1_old > RESERVE_CHANGE_THRESHOLD_PERCENT);

        if (triggered) {
            // If triggered, return true and the calldata for the response.
            // The response is to call `triggerCooldown()` on the ResponseContract.
            bytes memory responseData = abi.encodeWithSignature("triggerCooldown()");
            return (true, responseData);
        }

        return (false, "");
    }
}
