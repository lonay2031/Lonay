// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

abstract contract LonayStorage {
    uint256 internal constant GEN_COUNT = 20;
    // Scale factor 1000 allows 0.1% precision (e.g., 0.3% = 3, 20% = 200)
    uint256 internal constant PCT_SCALE = 1000;

    address internal constant USDT_ADDRESS = 0x55d398326f99059fF775485246999027B3197955;
    address internal vaultNftContract;
    uint256 internal constant VAULT_NFT_ID = 7850838;

    uint256 internal constant USDT_TO_LIQUIDITY_RATE = 887650854172522075762093778271;
    uint256 internal constant MIN_AMOUNT = 1 * 10**18;

    // Generation profit share rates out of investor plan profit (scaled by 1000)
    uint256[20] internal GEN_RATES = [
        200, // Gen 1: 20.0%
        120, // Gen 2: 12.0%
        100, // Gen 3: 10.0%
         90, // Gen 4:  9.0%
         80, // Gen 5:  8.0%
         70, // Gen 6:  7.0%
         60, // Gen 7:  6.0%
         50, // Gen 8:  5.0%
         40, // Gen 9:  4.0%
         30, // Gen 10: 3.0%
         25, // Gen 11: 2.5%
         21, // Gen 12: 2.1%
         20, // Gen 13: 2.0%
         19, // Gen 14: 1.9%
         17, // Gen 15: 1.7%
         15, // Gen 16: 1.5%
         12, // Gen 17: 1.2%
         10, // Gen 18: 1.0%
          7, // Gen 19: 0.7%
          5  // Gen 20: 0.5%
    ];

    // Single-deposit unlock requirement for each generation (100 USDT up to 2000 USDT)
    uint256[20] internal GEN_MIN_SINGLE_DEPOSIT = [
         100 * 10**18,
         200 * 10**18,
         300 * 10**18,
         400 * 10**18,
         500 * 10**18,
         600 * 10**18,
         700 * 10**18,
         800 * 10**18,
         900 * 10**18,
        1000 * 10**18,
        1100 * 10**18,
        1200 * 10**18,
        1300 * 10**18,
        1400 * 10**18,
        1500 * 10**18,
        1600 * 10**18,
        1700 * 10**18,
        1800 * 10**18,
        1900 * 10**18,
        2000 * 10**18
    ];

    struct Investment {
        uint256 id;
        address investor;
        uint256 amount;
        uint256 planId;
        uint256 profitPercentScaled; // scaled by 1000 (e.g., 0.3% = 3, 25% = 250)
        uint256 startTime;
        uint256 duration;
        uint256 totalGenPaid;
        bool processed;
        bool earlyWithdrawn;
    }

    struct UserGenData {
        uint256[20] counts;
        uint256[20] volumes;
        uint256 totalEarnings;
        address referrer;
        uint256 directReferralCount;
        uint256 teamVolume;
        uint256 totalInvested;
        uint256 maxSingleDeposit;
    }

    uint256 internal nextInvestmentId;
    uint256 internal investmentCursor;

    address[] internal registeredUsers;
    mapping(address => bool) internal isUser;

    mapping(uint256 => Investment) internal investments;
    mapping(address => address) internal referrerOf;
    mapping(address => address[]) internal directReferrals;
    mapping(address => uint256) internal userTotalGenEarnings;
    mapping(address => uint256) internal userTeamVolume;
    mapping(address => uint256[20]) internal userGenCount;
    mapping(address => uint256[20]) internal userGenVolume;
    mapping(address => uint256[]) internal userInvestments;
    mapping(address => uint256) internal userTotalInvested;
    mapping(address => uint256) internal userMaxSingleDeposit;

    event PoolEvent(uint256 indexed id, string itemType, address indexed user, uint256 amount, bool success);
}
