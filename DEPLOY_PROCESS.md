# Deployment Process

This document outlines the process for deploying the contracts in this project.

## 1. Deploying Mock Contracts

The mock contracts are deployed using Foundry. A script is provided to deploy the `MockERC20` contract.

To deploy the mock contracts, run the following command:

```bash
./deploy/deploy_mocks.sh
```

This will deploy the `MockERC20` contract with the name "MockToken" and symbol "MTK". You will need to have Foundry installed and configured.

## 2. Deploying the LiquidityPoolTrap Contract

The `LiquidityPoolTrap` contract is deployed using the Drosera CLI. This is a manual process.

### Drosera Configuration

The deployment is configured in the `drosera.toml` file. This file contains the trap configuration, including the path to the compiled contract, the response contract address, and other parameters.

Make sure the `drosera.toml` file is correctly configured before deploying.

### Deployment Command

To deploy the trap, run the following command:

```bash
./deploy/deploy.sh
```

This script is a wrapper around the `drosera` CLI command:

```bash
drosera traps deploy LP_Trap
```

This command will deploy the trap named `LP_Trap` as defined in your `drosera.toml` file. You will need to have the Drosera CLI installed and configured. The deployment receipt will be saved to `deploy/trap_deployment_receipt.txt`.
eed to have the Drosera CLI installed and configured.
