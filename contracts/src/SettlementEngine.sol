// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import {Pausable} from "@openzeppelin/contracts/utils/Pausable.sol";

/// @notice Atomic two-leg DvP with threshold EIP-712 attestations and replay protection.
contract SettlementEngine is AccessControl, ReentrancyGuard, Pausable {
    using SafeERC20 for IERC20;
    bytes32 public constant ATTESTER_ROLE = keccak256("ATTESTER_ROLE");
    bytes32 private constant DOMAIN_TYPEHASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
    bytes32 private constant TRADE_TYPEHASH = keccak256("Trade(bytes32 tradeId,address asset,address cash,address seller,address buyer,uint256 assetAmount,uint256 cashAmount,uint256 expiry,uint256 nonce)");
    bytes32 private constant NAME_HASH = keccak256("TriLedgerSettlement");
    bytes32 private constant VERSION_HASH = keccak256("1");
    uint8 public immutable threshold;
    mapping(bytes32 => bool) public settled;
    mapping(address => uint256) public nonces;
    error InvalidTrade(); error AlreadySettled(); error InsufficientSignatures(); error InvalidSignature();
    event DvPSettled(bytes32 indexed tradeId, address indexed seller, address indexed buyer, uint256 assetAmount, uint256 cashAmount);

    constructor(address admin, uint8 threshold_) { require(threshold_ > 0); threshold = threshold_; _grantRole(DEFAULT_ADMIN_ROLE, admin); }
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) { _pause(); }
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) { _unpause(); }

    function settle(bytes32 tradeId, IERC20 asset, IERC20 cash, address seller, address buyer,
        uint256 assetAmount, uint256 cashAmount, uint256 expiry, uint256 nonce, bytes[] calldata signatures)
        external nonReentrant whenNotPaused {
        if (settled[tradeId]) revert AlreadySettled();
        if (tradeId == bytes32(0) || seller == address(0) || buyer == address(0) || seller == buyer || expiry < block.timestamp || nonce != nonces[seller]) revert InvalidTrade();
        bytes32 domain = keccak256(abi.encode(DOMAIN_TYPEHASH, NAME_HASH, VERSION_HASH, block.chainid, address(this)));
        bytes32 body = keccak256(abi.encode(TRADE_TYPEHASH, tradeId, address(asset), address(cash), seller, buyer, assetAmount, cashAmount, expiry, nonce));
        bytes32 digest = keccak256(abi.encodePacked("\x19\x01", domain, body));
        address previous;
        uint256 valid;
        for (uint256 i; i < signatures.length; ++i) {
            bytes calldata sig = signatures[i];
            if (sig.length != 65) revert InvalidSignature();
            bytes32 r; bytes32 s; uint8 v;
            assembly { r := calldataload(sig.offset) s := calldataload(add(sig.offset, 32)) v := byte(0, calldataload(add(sig.offset, 64))) }
            address signer = ecrecover(digest, v, r, s);
            if (signer <= previous || !hasRole(ATTESTER_ROLE, signer)) revert InvalidSignature();
            previous = signer; ++valid;
        }
        if (valid < threshold) revert InsufficientSignatures();
        settled[tradeId] = true; nonces[seller] = nonce + 1;
        asset.safeTransferFrom(seller, buyer, assetAmount);
        cash.safeTransferFrom(buyer, seller, cashAmount);
        emit DvPSettled(tradeId, seller, buyer, assetAmount, cashAmount);
    }
}
