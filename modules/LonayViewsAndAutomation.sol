// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../storage/LonayStorage.sol";

abstract contract LonayViewsAndAutomation is LonayStorage {
    function USDT() external view returns (address) {
        return USDT_ADDRESS;
    }

    function NonfungiblePositionManager() external view returns (address) {
        return vaultNftContract;
    }

    function totalRegisteredUsers() external view returns (uint256) {
        return registeredUsers.length;
    }

    function getRegisteredUsers(uint256 cursor, uint256 limit) external view returns (address[] memory) {
        uint256 total = registeredUsers.length;
        if (cursor >= total || limit == 0) {
            return new address[](0);
        }

        uint256 end = cursor + limit;
        if (end > total) {
            end = total;
        }

        address[] memory list = new address[](end - cursor);
        for (uint256 i = cursor; i < end; i++) {
            list[i - cursor] = registeredUsers[i];
        }
        return list;
    }

    function _hasMatureInvestmentInWindow(uint256 startIdx, uint256 maxBatch) internal view returns (bool) {
        uint256 totalInv = nextInvestmentId;
        if (totalInv == 0 || startIdx >= totalInv) {
            return false;
        }

        uint256 scanned = 0;
        uint256 i = startIdx;
        while (scanned < maxBatch) {
            Investment memory inv = investments[i];
            if (!inv.processed && !inv.earlyWithdrawn && block.timestamp >= inv.startTime + inv.duration) {
                return true;
            }
            scanned++;
            i++;
            if (i >= totalInv) {
                i = 0;
            }
        }
        return false;
    }

    function Chainlink() external view returns (bool) {
        uint256 startIdx = investmentCursor >= nextInvestmentId ? 0 : investmentCursor;
        return _hasMatureInvestmentInWindow(startIdx, 20);
    }

    function View_plans(address user, uint256 invCursor, uint256 invLimit) external view returns (
        UserGenData memory userData,
        Investment[] memory activeInvestments
    ) {
        userData = UserGenData({
            counts: userGenCount[user],
            volumes: userGenVolume[user],
            totalEarnings: userTotalGenEarnings[user],
            referrer: referrerOf[user],
            directReferralCount: directReferrals[user].length,
            teamVolume: userTeamVolume[user],
            totalInvested: userTotalInvested[user],
            maxSingleDeposit: userMaxSingleDeposit[user]
        });

        activeInvestments = _getUserActiveInvestmentsPaged(user, invCursor, invLimit);
    }

    function _getUserActiveInvestmentsPaged(address user, uint256 cursor, uint256 limit) internal view returns (Investment[] memory) {
        uint256[] memory ids = userInvestments[user];
        if (cursor >= ids.length || limit == 0) {
            return new Investment[](0);
        }

        uint256 end = cursor + limit;
        if (end > ids.length) {
            end = ids.length;
        }

        uint256 activeCount = 0;
        for (uint256 i = cursor; i < end; i++) {
            Investment memory inv = investments[ids[i]];
            if (!inv.processed && !inv.earlyWithdrawn) {
                activeCount++;
            }
        }

        Investment[] memory list = new Investment[](activeCount);
        uint256 idx = 0;
        for (uint256 j = cursor; j < end; j++) {
            Investment memory inv = investments[ids[j]];
            if (!inv.processed && !inv.earlyWithdrawn) {
                list[idx] = inv;
                idx++;
            }
        }

        return list;
    }
}
