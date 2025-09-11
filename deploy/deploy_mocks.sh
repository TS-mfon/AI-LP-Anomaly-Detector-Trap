#!/bin/bash
forge create src/mocks/MockERC20.sol:MockERC20 --constructor-args "MockToken" "MTK" > deploy/mock_deployment_receipt.txt
