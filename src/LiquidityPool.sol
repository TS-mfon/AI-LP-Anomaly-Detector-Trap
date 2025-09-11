// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {IERC20} from "./interfaces/IERC20.sol";
import {ReentrancyGuard} from "openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

import {ReentrancyGuard} from "openzeppelin-contracts/contracts/utils/ReentrancyGuard.sol";

contract LiquidityPool is ReentrancyGuard {
    IERC20 public immutable token0;
    IERC20 public immutable token1;
    address public guardian;

    uint256 public reserve0;
    uint256 public reserve1;

    bool public cooldownActive = false;
    uint256 public constant COOLDOWN_THRESHOLD = 5 * 1e17; // 0.5 of the token

    event Swap(address indexed sender, uint amount0In, uint amount1In, uint amount0Out, uint amount1Out);
    event CooldownStateChanged(bool newState);

    constructor(address _token0, address _token1, address _guardian) {
        token0 = IERC20(_token0);
        token1 = IERC20(_token1);
        guardian = _guardian;
    }

    function _update(uint256 _reserve0, uint256 _reserve1) internal {
        reserve0 = _reserve0;
        reserve1 = _reserve1;
    }

    function addLiquidity(uint256 _amount0, uint256 _amount1) external nonReentrant {
        token0.transferFrom(msg.sender, address(this), _amount0);
        token1.transferFrom(msg.sender, address(this), _amount1);
        _update(token0.balanceOf(address(this)), token1.balanceOf(address(this)));
    }

    function getAmountOut(uint256 amountIn, uint256 _reserveIn, uint256 _reserveOut) internal pure returns (uint256 amountOut) {
        require(amountIn > 0, "Amount in must be positive");
        require(_reserveIn > 0 && _reserveOut > 0, "Reserves must be positive");
        uint256 amountInWithFee = amountIn * 997;
        uint256 numerator = amountInWithFee * _reserveOut;
        uint256 denominator = (_reserveIn * 1000) + amountInWithFee;
        amountOut = numerator / denominator;
    }

    function swap(address _tokenIn, uint256 _amountIn) external nonReentrant {
        require(_tokenIn == address(token0) || _tokenIn == address(token1), "Invalid token");

        if (cooldownActive) {
            require(_amountIn <= COOLDOWN_THRESHOLD, "Cooldown: Swap amount too high");
        }

        uint256 amountOut;
        if (_tokenIn == address(token0)) {
            token0.transferFrom(msg.sender, address(this), _amountIn);
            amountOut = getAmountOut(_amountIn, reserve0, reserve1);
            token1.transfer(msg.sender, amountOut);
        } else {
            token1.transferFrom(msg.sender, address(this), _amountIn);
            amountOut = getAmountOut(_amountIn, reserve1, reserve0);
            token0.transfer(msg.sender, amountOut);
        }

        _update(token0.balanceOf(address(this)), token1.balanceOf(address(this)));
        emit Swap(msg.sender, _tokenIn == address(token0) ? _amountIn : 0, _tokenIn == address(token1) ? _amountIn : 0, _tokenIn == address(token1) ? amountOut : 0, _tokenIn == address(token0) ? amountOut : 0);
    }

    function setCooldown(bool _newState) external {
        require(msg.sender == guardian, "unauthorized");
        cooldownActive = _newState;
        emit CooldownStateChanged(_newState);
    }

    function setGuardian(address _newGuardian) external {
        require(msg.sender == guardian, "unauthorized");
        guardian = _newGuardian;
    }
}
