// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {LiquidityPool} from "./LiquidityPool.sol";

contract ResponseContract {
    // This address is hardcoded. In a real deployment, this would be
    // the address of the main LiquidityPool contract deployed via Foundry.
    LiquidityPool constant liquidityPool = LiquidityPool(0xF62849F9A0B5Bf2913b396098F7c7019b51A820a);

    /// @notice Called by the Drosera keeper to trigger the cooldown mechanism.
    function triggerCooldown() external {
        liquidityPool.setCooldown(true);
    }
}
