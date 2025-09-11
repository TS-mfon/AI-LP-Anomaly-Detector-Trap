import {LiquidityPool} from "./LiquidityPool.sol";

contract ResponseContract {
    LiquidityPool public immutable liquidityPool;
    address public immutable guardian;

    constructor(address _poolAddress, address _guardian) {
        liquidityPool = LiquidityPool(_poolAddress);
        guardian = _guardian;
    }

    /// @notice Called by the Drosera keeper to trigger the cooldown mechanism.
    function triggerCooldown() external {
        require(msg.sender == guardian, "unauthorized");
        liquidityPool.setCooldown(true);
    }
}
