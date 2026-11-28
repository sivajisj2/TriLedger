// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @notice Minimal eligibility registry for synthetic development identities.
contract IdentityRegistry is Ownable {
    struct Identity { bool eligible; uint64 expiresAt; }
    mapping(address => Identity) public identities;
    error ZeroAddress();
    error NotEligible(address investor);
    event EligibilityUpdated(address indexed investor, bool eligible, uint64 expiresAt);

    constructor(address admin) Ownable(admin) {}

    function setEligibility(address investor, bool eligible, uint64 expiresAt) external onlyOwner {
        if (investor == address(0)) revert ZeroAddress();
        identities[investor] = Identity(eligible, expiresAt);
        emit EligibilityUpdated(investor, eligible, expiresAt);
    }

    function isEligible(address investor) public view returns (bool) {
        Identity memory identity = identities[investor];
        return identity.eligible && identity.expiresAt >= block.timestamp;
    }

    function requireEligible(address investor) external view {
        if (!isEligible(investor)) revert NotEligible(investor);
    }
}
