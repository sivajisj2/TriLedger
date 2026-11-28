// SPDX-License-Identifier: MIT
pragma solidity 0.8.26;
import {Test} from "forge-std/Test.sol";
import {IdentityRegistry} from "../src/IdentityRegistry.sol";
import {RegulatedAssetToken} from "../src/RegulatedAssetToken.sol";

contract IdentityRegistryTest is Test {
    IdentityRegistry registry; RegulatedAssetToken token; address alice = address(0xA11CE);
    function setUp() public { registry = new IdentityRegistry(address(this)); token = new RegulatedAssetToken("Synthetic Equity", "SE", address(this), registry); }
    function testMintAndTransferRequireEligibility() public {
        vm.expectRevert(abi.encodeWithSelector(RegulatedAssetToken.Ineligible.selector, alice)); token.mint(alice, 1 ether);
        registry.setEligibility(alice, true, uint64(block.timestamp + 1 days)); token.mint(alice, 1 ether); assertEq(token.balanceOf(alice), 1 ether);
    }
    function testExpiredIdentityCannotTransfer() public {
        registry.setEligibility(alice, true, uint64(block.timestamp + 10)); token.mint(alice, 1 ether); vm.warp(block.timestamp + 11);
        vm.prank(alice); vm.expectRevert(); token.transfer(address(2), 1);
    }
}
