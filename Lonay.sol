// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "./libraries/SecurityAndSafeERC20.sol";
import "./modules/VaultAndReferralEngine.sol";
import "./modules/LonayViewsAndAutomation.sol";

contract Lonay is AccessAndReentrancyGuard, VaultAndReferralEngine, LonayViewsAndAutomation {
    constructor(address _vaultNftContract) {
        require(_vaultNftContract != address(0), "Invalid vault NFT address");
        vaultNftContract = _vaultNftContract;
    }

    function invest(uint256 amount, uint256 planId, address referrer) external nonReentrant {
        require(amount >= MIN_AMOUNT, "Min 1 USDT");
        require(planId <= 4, "Invalid plan");

        if (!isUser[msg.sender]) {
            isUser[msg.sender] = true;
            registeredUsers.push(msg.sender);
        }

        if (amount > userMaxSingleDeposit[msg.sender]) {
            userMaxSingleDeposit[msg.sender] = amount;
        }

        if (referrerOf[msg.sender] == address(0) && referrer != msg.sender && referrer != address(0)) {
            referrerOf[msg.sender] = referrer;
            directReferrals[referrer].push(msg.sender);
            _updateDirectGenData(msg.sender);
        }

        _addLiquidityToNFT(msg.sender, amount);
        userTotalInvested[msg.sender] += amount;

        (uint256 profitScaled, uint256 dur) = _planConfig(planId);

        uint256 genPaid = _distributeGenerations(msg.sender, amount, profitScaled);

        uint256 invId = nextInvestmentId++;
        investments[invId] = Investment({
            id: invId,
            investor: msg.sender,
            amount: amount,
            planId: planId,
            profitPercentScaled: profitScaled,
            startTime: block.timestamp,
            duration: dur,
            totalGenPaid: genPaid,
            processed: false,
            earlyWithdrawn: false
        });

        userInvestments[msg.sender].push(invId);
        _updateTeamVolume(msg.sender, amount);

        emit PoolEvent(invId, "INVESTMENT_CREATED", msg.sender, amount, true);
    }

    function claimEarnings() external nonReentrant {
        uint256 earnings = userTotalGenEarnings[msg.sender];
        require(earnings > 0, "No earnings to claim");

        userTotalGenEarnings[msg.sender] = 0;

        _withdrawFromNFT(msg.sender, earnings);

        emit PoolEvent(0, "EARNINGS_CLAIMED", msg.sender, earnings, true);
    }

    function claimLiquidity(uint256 invId) external nonReentrant {
        Investment storage inv = investments[invId];
        require(inv.investor == msg.sender, "Not investment owner");
        require(!inv.processed && !inv.earlyWithdrawn, "Already settled");

        inv.earlyWithdrawn = true;
        inv.processed = true;

        uint256 refundable = inv.amount;
        if (refundable > inv.totalGenPaid) {
            refundable -= inv.totalGenPaid;
        } else {
            refundable = 0;
        }

        if (refundable > 0) {
            _withdrawFromNFT(inv.investor, refundable);
        }

        emit PoolEvent(invId, "EARLY_WITHDRAWAL", msg.sender, refundable, true);
    }

    function settleInvestment(uint256 invId) external nonReentrant {
        Investment storage inv = investments[invId];
        require(inv.investor == msg.sender, "Not your investment");
        require(!inv.processed && !inv.earlyWithdrawn, "Already settled");
        require(block.timestamp >= inv.startTime + inv.duration, "Investment not matured");

        inv.processed = true;
        uint256 profit = (inv.amount * inv.profitPercentScaled) / PCT_SCALE;
        uint256 totalReturn = inv.amount + profit;

        _withdrawFromNFT(inv.investor, totalReturn);

        emit PoolEvent(invId, "INVESTMENT_MATURED", inv.investor, totalReturn, true);
    }

    function pool() external nonReentrant {
        uint256 totalInv = nextInvestmentId;
        if (totalInv == 0) {
            investmentCursor = 0;
            return;
        }

        uint256 processedCount = 0;
        uint256 maxBatch = 20;
        uint256 i = investmentCursor >= totalInv ? 0 : investmentCursor;
        uint256 steps = 0;

        while (steps < totalInv && processedCount < maxBatch) {
            Investment storage inv = investments[i];

            if (!inv.processed && !inv.earlyWithdrawn && block.timestamp >= inv.startTime + inv.duration) {
                inv.processed = true;
                uint256 profit = (inv.amount * inv.profitPercentScaled) / PCT_SCALE;
                uint256 totalReturn = inv.amount + profit;

                _withdrawFromNFT(inv.investor, totalReturn);

                emit PoolEvent(i, "INVESTMENT_MATURED", inv.investor, totalReturn, true);
                processedCount++;
            }

            steps++;
            i++;
            if (i >= totalInv) {
                i = 0;
            }
        }

        investmentCursor = (i >= totalInv) ? 0 : i;
    }
}
