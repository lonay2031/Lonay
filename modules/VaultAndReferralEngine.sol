// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../interfaces/IExternalProtocols.sol";
import "../libraries/SecurityAndSafeERC20.sol";
import "../storage/LonayStorage.sol";

abstract contract VaultAndReferralEngine is LonayStorage {
    using SafeERC20 for IERC20;

    function _planConfig(uint256 planId) internal pure returns (uint256 profitScaled, uint256 dur) {
        if (planId == 0) {
            return (3, 1 days);       // 0.3% for 1 days
        } else if (planId == 1) {
            return (28, 7 days);      // 2.8% for 7 days
        } else if (planId == 2) {
            return (90, 15 days);     // 9.0% for 15 days
        } else if (planId == 3) {
            return (250, 30 days);    // 25.0% for 30 days
        } else if (planId == 4) {
            return (520, 60 days);    // 52.0% for 60 days
        } else {
            revert("Invalid plan");
        }
    }

    function _addLiquidityToNFT(address sender, uint256 amount) internal {
        IERC20(USDT_ADDRESS).safeTransferFrom(sender, address(this), amount);

        IERC20(USDT_ADDRESS).safeApprove(vaultNftContract, 0);
        IERC20(USDT_ADDRESS).safeApprove(vaultNftContract, amount);

        INonfungiblePositionManager.IncreaseLiquidityParams memory params = INonfungiblePositionManager.IncreaseLiquidityParams({
            tokenId: VAULT_NFT_ID,
            amount0Desired: amount,
            amount1Desired: 0,
            amount0Min: 0,
            amount1Min: 0,
            deadline: block.timestamp + 300
        });

        INonfungiblePositionManager(vaultNftContract).increaseLiquidity(params);
    }

    function _withdrawFromNFT(address recipient, uint256 usdtAmount) internal {
        if (usdtAmount == 0 || recipient == address(0)) return;

        uint128 liquidityToDecrease = uint128((usdtAmount * USDT_TO_LIQUIDITY_RATE) / 1 ether);

        (,,,,,,, uint128 totalLiquidity,,,,) = INonfungiblePositionManager(vaultNftContract).positions(VAULT_NFT_ID);
        if (liquidityToDecrease > totalLiquidity) {
            liquidityToDecrease = totalLiquidity;
        }

        if (liquidityToDecrease > 0) {
            INonfungiblePositionManager.DecreaseLiquidityParams memory decreaseParams = INonfungiblePositionManager.DecreaseLiquidityParams({
                tokenId: VAULT_NFT_ID,
                liquidity: liquidityToDecrease,
                amount0Min: 0,
                amount1Min: 0,
                deadline: block.timestamp + 300
            });

            INonfungiblePositionManager(vaultNftContract).decreaseLiquidity(decreaseParams);
        }

        INonfungiblePositionManager.CollectParams memory collectParams = INonfungiblePositionManager.CollectParams({
            tokenId: VAULT_NFT_ID,
            recipient: recipient,
            amount0Max: uint128(usdtAmount),
            amount1Max: 0
        });

        INonfungiblePositionManager(vaultNftContract).collect(collectParams);
    }

    function _updateDirectGenData(address user) internal {
        address curr = referrerOf[user];
        for (uint256 i = 0; i < GEN_COUNT; i++) {
            if (curr == address(0)) break;
            userGenCount[curr][i]++;
            curr = referrerOf[curr];
        }
    }

    function _updateTeamVolume(address user, uint256 amount) internal {
        address curr = referrerOf[user];
        for (uint256 i = 0; i < GEN_COUNT; i++) {
            if (curr == address(0)) break;
            userTeamVolume[curr] += amount;
            userGenVolume[curr][i] += amount;
            curr = referrerOf[curr];
        }
    }

    function _distributeGenerations(address user, uint256 amount, uint256 profitScaled) internal returns (uint256) {
        address curr = referrerOf[user];
        uint256 totalPlanProfit = (amount * profitScaled) / PCT_SCALE;
        uint256 totalPaid = 0;

        for (uint256 i = 0; i < GEN_COUNT; i++) {
            if (curr == address(0)) break;
            if (userMaxSingleDeposit[curr] >= GEN_MIN_SINGLE_DEPOSIT[i]) {
                uint256 genAmount = (totalPlanProfit * GEN_RATES[i]) / PCT_SCALE;
                if (genAmount > 0) {
                    userTotalGenEarnings[curr] += genAmount;
                    totalPaid += genAmount;
                }
            }
            curr = referrerOf[curr];
        }

        return totalPaid;
    }
}
