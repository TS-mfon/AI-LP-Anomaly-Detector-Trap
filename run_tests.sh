#!/bin/bash
cd /workspace/drosera-lp-anomaly-detector
git init
git submodule add https://github.com/foundry-rs/forge-std lib/forge-std
forge test
