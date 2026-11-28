// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";
import {IdentityRegistry} from "./IdentityRegistry.sol";

/// @notice Transfer-restricted ERC-20 for synthetic permissioned-market testing.
/// This contract is not a claim of ERC-3643 conformance.
contract RegulatedAssetToken is ERC20, AccessControl, Pausable {
    bytes32 public constant ISSUER_ROLE = keccak256("ISSUER_ROLE");
    IdentityRegistry public immutable identityRegistry;
    mapping(address => bool) public frozen;
    error Ineligible(address account);
    error Frozen(address account);

    constructor(string memory name_, string memory symbol_, address admin, IdentityRegistry registry)
        ERC20(name_, symbol_) { identityRegistry = registry; _grantRole(DEFAULT_ADMIN_ROLE, admin); _grantRole(ISSUER_ROLE, admin); }

    function mint(address to, uint256 amount) external onlyRole(ISSUER_ROLE) { _mint(to, amount); }
    function burn(address from, uint256 amount) external onlyRole(ISSUER_ROLE) { _burn(from, amount); }
    function setFrozen(address account, bool value) external onlyRole(DEFAULT_ADMIN_ROLE) { frozen[account] = value; }
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) { _pause(); }
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) { _unpause(); }

    function _update(address from, address to, uint256 value) internal override whenNotPaused {
        if (from != address(0) && (frozen[from] || !identityRegistry.isEligible(from))) revert Ineligible(from);
        if (to != address(0) && (frozen[to] || !identityRegistry.isEligible(to))) revert Ineligible(to);
        super._update(from, to, value);
    }
}
