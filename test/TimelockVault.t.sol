// SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.13;

import "forge-std/Test.sol";
import "src/Timelock.sol";

contract TimelockVaultTest is Test {
    TimelockVault tv;

    address owner = address(0xA11CE);
    address beneficiary = address(0xBEEF);
    address beneficiary2 = address(0xCAFE);
    address other = address(0xDEAD);

    function setUp() public {
        tv = new TimelockVault();
        vm.deal(owner, 10 ether);
        vm.deal(beneficiary, 0);
        vm.deal(beneficiary2, 0);
        vm.deal(other, 1 ether);
    }

    function testDepositAndWithdraw() public {
        vm.prank(owner);
        tv.deposit{value: 1 ether}(beneficiary, 1 days);

        uint256 count = tv.getVaultCount(owner);
        assertEq(count, 1);

        assertEq(beneficiary.balance, 0);

        vm.warp(block.timestamp + 1 days + 1);

        vm.prank(owner);
        tv.withdraw(0);

        assertEq(beneficiary.balance, 1 ether);

        uint256 bal = tv.getVaultBalance(owner, 0);
        address ben = tv.getVaultBeneficiary(owner, 0);
        uint256 lt = tv.getVaultLockTime(owner, 0);
        uint256 ut = tv.getVaultUnlockTime(owner, 0);
        bool exists = tv.getVaultExists(owner, 0);
        assertEq(bal, 0);
        assertTrue(!exists);
    }

    function testBeneficiaryClaim() public {
        vm.prank(owner);
        tv.deposit{value: 2 ether}(beneficiary, 2 days);

        vm.warp(block.timestamp + 2 days + 1);

        vm.prank(beneficiary);
        tv.claim(owner, 0);

        assertEq(beneficiary.balance, 2 ether);

        uint256 bal = tv.getVaultBalance(owner, 0);
        address ben = tv.getVaultBeneficiary(owner, 0);
        uint256 lt = tv.getVaultLockTime(owner, 0);
        uint256 ut = tv.getVaultUnlockTime(owner, 0);
        bool exists = tv.getVaultExists(owner, 0);
        assertEq(bal, 0);
        assertTrue(!exists);
    }

    function testMultipleVaultsAndClaims() public {
        vm.prank(owner);
        tv.deposit{value: 1 ether}(beneficiary, 1 days);
        vm.prank(owner);
        tv.deposit{value: 3 ether}(beneficiary2, 2 days);

        assertEq(tv.getVaultCount(owner), 2);

        vm.prank(beneficiary);
        vm.expectRevert(bytes("Vault is locked"));
        tv.claim(owner, 0);

        vm.warp(block.timestamp + 1 days + 1);

        vm.prank(beneficiary);
        tv.claim(owner, 0);
        assertEq(beneficiary.balance, 1 ether);

        vm.prank(beneficiary2);
        vm.expectRevert(bytes("Vault is locked"));
        tv.claim(owner, 1);

        vm.warp(block.timestamp + 2 days + 2);

        vm.prank(beneficiary2);
        tv.claim(owner, 1);
        assertEq(beneficiary2.balance, 3 ether);
    }

    function testDepositMoreAndWithdrawSums() public {
        vm.prank(owner);
        tv.deposit{value: 1 ether}(beneficiary, 1 days);

        vm.prank(owner);
        tv.depositMore{value: 2 ether}(0);

        vm.warp(block.timestamp + 1 days + 1);

        vm.prank(owner);
        tv.withdraw(0);

        assertEq(beneficiary.balance, 3 ether);
    }

    function testInvalidsAndReverts() public {
        vm.prank(owner);
        vm.expectRevert(bytes("Amount must be greater than zero"));
        tv.deposit{value: 0}(beneficiary, 1 days);

        vm.prank(owner);
        vm.expectRevert(bytes("Lock duration must be greater than zero"));
        tv.deposit{value: 1 ether}(beneficiary, 0);

        vm.prank(owner);
        vm.expectRevert(bytes("Invalid vault index"));
        tv.depositMore(0);

        vm.prank(other);
        vm.expectRevert(bytes("Invalid vault index"));
        tv.withdraw(0);

        vm.prank(owner);
        tv.deposit{value: 1 ether}(beneficiary, 1 days);

        vm.warp(block.timestamp + 1 days + 1);
        vm.prank(other);
        vm.expectRevert(bytes("Not the beneficiary"));
        tv.claim(owner, 0);
    }

    function testGetVaultReturnsZeroForOutOfBounds() public {
        uint256 bal = tv.getVaultBalance(owner, 0);
        address ben = tv.getVaultBeneficiary(owner, 0);
        uint256 lt = tv.getVaultLockTime(owner, 0);
        uint256 ut = tv.getVaultUnlockTime(owner, 0);
        bool exists = tv.getVaultExists(owner, 0);
        assertEq(bal, 0);
        assertEq(ben, address(0));
        assertEq(lt, 0);
        assertEq(ut, 0);
        assertTrue(!exists);
    }
}
