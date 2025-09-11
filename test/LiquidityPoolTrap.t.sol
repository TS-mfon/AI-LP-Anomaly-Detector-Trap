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
    address internal constant GUARDIAN = address(0xABCDEF);
    uint256 internal constant INITIAL_LIQUIDITY = 1000 * 1e18;

    function setUp() public {
        // Deploy mock tokens
        token0 = new MockERC20("Token A", "TKNA", 18);
        token1 = new MockERC20("Token B", "TKNB", 18);

        // Deploy the contracts
        pool = new LiquidityPool(address(token0), address(token1), address(this));
        response = new ResponseContract(address(pool), GUARDIAN);
        trap = new LiquidityPoolTrap(address(pool), address(token0), address(token1));

        // Set the guardian of the pool to be the response contract
        pool.setGuardian(address(response));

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

        // 4. Check if the trap should respond (newest data first)
        bytes[] memory collectedData = new bytes[](2);
        collectedData[0] = data_after;
        collectedData[1] = data_before;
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

        // 4. Check if the trap should respond (newest data first)
        bytes[] memory collectedData = new bytes[](2);
        collectedData[0] = data_after;
        collectedData[1] = data_before;
        (bool should, bytes memory responseData) = trap.shouldRespond(collectedData);

        // 5. Assert that it SHOULD respond with the correct data
        assertTrue(should, "Trap should respond to a large swap");
        assertEq(responseData, bytes(""), "Response data should be empty");
    }

    function test_ResponseContractTriggersCooldown() public {
        // Ensure cooldown is initially false
        assertFalse(pool.cooldownActive(), "Cooldown should be initially false");

        // Simulate the Drosera guardian calling the response contract
        vm.prank(GUARDIAN);
        response.triggerCooldown();

        // Assert that the cooldown is now active on the main pool
        assertTrue(pool.cooldownActive(), "Cooldown should be active after response");
    }

    function test_Revert_UnauthorizedTriggerCooldown() public {
        vm.expectRevert("unauthorized");
        response.triggerCooldown();
    }

    function test_Revert_UnauthorizedSetCooldown() public {
        vm.expectRevert("unauthorized");
        pool.setCooldown(true);
    }
}
