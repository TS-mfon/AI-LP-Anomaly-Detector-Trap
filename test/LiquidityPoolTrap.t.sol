// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {LiquidityPoolTrap} from "../src/LiquidityPoolTrap.sol";
import {LiquidityPool} from "../src/LiquidityPool.sol";
import {ResponseContract} from "../src/ResponseContract.sol";
import {MockERC20} from "../src/mocks/MockERC20.sol";

contract LiquidityPoolTrapTest is Test {
    LiquidityPoolTrap public trap;
    LiquidityPool public pool;
    ResponseContract public response;
    MockERC20 public token0;
    MockERC20 public token1;

    address internal constant ATTACKER = address(0xDEADBEEF);
    uint256 internal constant INITIAL_LIQUIDITY = 1000 * 1e18;

    function setUp() public {
        // Deploy mock tokens
        token0 = new MockERC20("Token A", "TKNA", 18);
        token1 = new MockERC20("Token B", "TKNB", 18);

        // Deploy the contracts
        // Note: In a real scenario, addresses in the trap would be hardcoded to these deployed addresses.
        // For this test, we assume they match the hardcoded values.
        pool = new LiquidityPool(address(token0), address(token1));
        response = new ResponseContract();
        trap = new LiquidityPoolTrap();

        // Mint initial liquidity and provide it to the pool
        token0.mint(address(this), INITIAL_LIQUIDITY);
        token1.mint(address(this), INITIAL_LIQUIDITY);
        token0.approve(address(pool), INITIAL_LIQUIDITY);
        token1.approve(address(pool), INITIAL_LIQUIDITY);
        pool.addLiquidity(INITIAL_LIQUIDITY, INITIAL_LIQUIDITY);
    }

    function test_ShouldNotRespondOnSmallSwap() public {
        // 1. Get initial state
        bytes memory data_before = trap.collect();

        // 2. Attacker performs a small swap (1% of reserve)
        uint256 smallSwapAmount = INITIAL_LIQUIDITY / 100;
        vm.startPrank(ATTACKER);
        token0.mint(ATTACKER, smallSwapAmount);
        token0.approve(address(pool), smallSwapAmount);
        pool.swap(address(token0), smallSwapAmount);
        vm.stopPrank();

        // 3. Get state after swap
        bytes memory data_after = trap.collect();

        // 4. Check if the trap should respond
        bytes[] memory collectedData = new bytes[](2);
        collectedData[0] = data_before;
        collectedData[1] = data_after;
        (bool should, ) = trap.shouldRespond(collectedData);

        // 5. Assert that it should NOT respond
        assertFalse(should, "Trap should not respond to a small swap");
    }

    function test_ShouldRespondOnLargeSwap() public {
        // 1. Get initial state
        bytes memory data_before = trap.collect();

        // 2. Attacker performs a large swap (40% of reserve, exceeding the 30% threshold)
        uint256 largeSwapAmount = INITIAL_LIQUIDITY * 40 / 100;
        vm.startPrank(ATTACKER);
        token0.mint(ATTACKER, largeSwapAmount);
        token0.approve(address(pool), largeSwapAmount);
        pool.swap(address(token0), largeSwapAmount);
        vm.stopPrank();

        // 3. Get state after swap
        bytes memory data_after = trap.collect();

        // 4. Check if the trap should respond
        bytes[] memory collectedData = new bytes[](2);
        collectedData[0] = data_before;
        collectedData[1] = data_after;
        (bool should, bytes memory responseData) = trap.shouldRespond(collectedData);

        // 5. Assert that it SHOULD respond with the correct data
        assertTrue(should, "Trap should respond to a large swap");
        bytes memory expectedResponse = abi.encodeWithSignature("triggerCooldown()");
        assertEq(responseData, expectedResponse, "Response data is incorrect");
    }

    function test_ResponseContractTriggersCooldown() public {
        // Ensure cooldown is initially false
        assertFalse(pool.cooldownActive(), "Cooldown should be initially false");

        // Simulate the Drosera keeper calling the response contract
        response.triggerCooldown();

        // Assert that the cooldown is now active on the main pool
        assertTrue(pool.cooldownActive(), "Cooldown should be active after response");
    }
}
