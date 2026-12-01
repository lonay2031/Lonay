// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../interfaces/IExternalProtocols.sol";

library SafeERC20 {
    function safeTransfer(IERC20 token, address to, uint256 value) internal {
        require(token.transfer(to, value), "SafeERC20: low-level transfer failed");
    }

    function safeTransferFrom(IERC20 token, address from, address to, uint256 value) internal {
        require(token.transferFrom(from, to, value), "SafeERC20: low-level transferFrom failed");
    }

    function safeApprove(IERC20 token, address spender, uint256 value) internal {
        require(token.approve(spender, value), "SafeERC20: low-level approve failed");
    }
}

abstract contract AccessAndReentrancyGuard {
    address internal _owner;
    uint256 private _status;

    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    modifier nonReentrant() {
        require(_status != 2, "ReentrancyGuard: reentrant call");
        _status = 2;
        _;
        _status = 1;
    }

    modifier onlyOwner() {
        require(msg.sender == _owner, "Unauthorized");
        _;
    }

    constructor() {
        _owner = address(0);
        _status = 1;
        emit OwnershipTransferred(address(0), address(0));
    }

    function owner() external view returns (address) {
        return _owner;
    }
}
