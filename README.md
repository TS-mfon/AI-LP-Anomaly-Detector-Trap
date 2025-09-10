# AI-Driven Liquidity Pool Anomaly Detector

Hello! I've designed this project as a proof-of-concept (PoC) to demonstrate how the Drosera protocol can be used to create reactive, AI-driven security measures for DeFi applications. This specific trap is designed to protect a liquidity pool from price manipulation attacks.

## The Problem: Price Manipulation

Decentralized exchanges (DEXs) rely on liquidity pools, which are smart contracts holding reserves of two or more tokens. The price of tokens in the pool is determined by the ratio of their reserves.

Attackers can exploit this by using a massive amount of capital (often from a flash loan) to execute a huge swap. This drastically alters the token ratio, artificially manipulating the price. They can then take advantage of this skewed price on another protocol (e.g., a lending platform that uses the DEX for its price oracle) before swapping back to repay the loan, leaving the liquidity pool drained and its providers with significant losses.

## The Solution: A Reactive Drosera Trap

This system uses a reactive approach to neutralize such threats in real-time. Instead of proactively trying to predict attacks, it constantly monitors the state of the liquidity pool and takes immediate, defensive action when an anomaly is detected.

### How It Works

The system is composed of three main smart contracts:

1.  **`LiquidityPool.sol` (The Main Contract):** This is a simplified automated market maker (AMM) contract. It holds token reserves and allows users to perform swaps. Crucially, it has a `setCooldown()` function that, when activated, restricts swaps to a small, fixed amount. This prevents an attacker from executing a large, manipulative trade.

2.  **`LiquidityPoolTrap.sol` (The Drosera Trap):** This is the heart of the security system. It's a stateless contract designed to work with the Drosera network.
    *   **`collect()`:** A Drosera keeper node calls this function at regular intervals (e.g., every block). It simply reads the current token reserves from the `LiquidityPool` contract and returns them.
    *   **`shouldRespond()`:** The keeper then feeds the collected data into this function. The function compares the latest reserves with the previous reading. If it detects that a single transaction has caused a massive, anomalous change in the reserves (e.g., more than 30% of a token's liquidity was drained), it flags the event as an attack. When triggered, it returns `true` and the precise instructions for the defensive action.

3.  **`ResponseContract.sol` (The Action Taker):** When the trap is triggered, the Drosera keeper immediately calls this contract. Its sole purpose is to execute the defensive action: it calls the `setCooldown(true)` function on the `LiquidityPool`, effectively neutralizing the threat by preventing further large swaps.

### The "AI" Element

While the on-chain logic is simple and deterministic, the "AI" component lies in the off-chain analysis performed by the Drosera network. The trap's logic—detecting anomalies based on deviations from a normal state (i.e., a stable reserve balance)—is a fundamental concept in AI-driven threat detection. In a more advanced implementation, the `RESERVE_CHANGE_THRESHOLD_PERCENT` could be dynamically adjusted by an off-chain machine learning model that analyzes historical trading data to better distinguish between normal volatility and a genuine attack.

## How to Test This Project

This project is built with Foundry. You can test the contracts to verify the logic:

1.  **Install Dependencies:**
    ```bash
    forge install
    ```

2.  **Run Tests:**
    ```bash
    forge test
    ```

The tests simulate two scenarios:
*   A small, legitimate swap that **does not** trigger the trap.
*   A large, manipulative swap that **does** trigger the trap and confirms the correct response action is generated.

This setup ensures that anyone can clone this repository and verify that the trap behaves exactly as expected.