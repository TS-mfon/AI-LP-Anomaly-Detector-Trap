#!/bin/bash

# This script is for deploying the LiquidityPoolTrap contract using the Drosera CLI.
# It assumes that you have the Drosera CLI installed and configured.
# It also assumes that you have a drosera.toml file in the root of the project.

# The following command will deploy the trap specified in the drosera.toml file.
# The trap is named 'LP_Trap' in the toml file.

drosera traps deploy LP_Trap > deploy/trap_deployment_receipt.txt
