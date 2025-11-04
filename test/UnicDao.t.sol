// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import {Test} from "forge-std/Test.sol";
import {UnicDao} from "../src/UnicDao.sol";

contract UnicDaoTest is Test {
    UnicDao dao;
    address member1 = address(0x1);
    address member2 = address(0x2);
    address outsider = address(0x3);

    function setUp() public {
        // Deploy contract
        dao = new UnicDao();

        // Label addresses for clarity in logs
        vm.label(member1, "Member1");
        vm.label(member2, "Member2");
        vm.label(outsider, "Outsider");

        // Make member1 and member2 join
        vm.startPrank(member1);
        dao.joinDAO();
        vm.stopPrank();

        vm.startPrank(member2);
        dao.joinDAO();
        vm.stopPrank();
    }

    function testJoinDAO() public {
        // Verify membership
        assertTrue(dao.isMember(member1));
        assertTrue(dao.isMember(member2));
        assertFalse(dao.isMember(outsider));
    }

    function testCreateProposal() public {
        vm.startPrank(member1);
        dao.createProposal("Fund community wallet", 2);
        vm.stopPrank();

        // Check proposal exists
        (, , address creator, , , , , ) = dao.proposals(0);
        assertEq(creator, member1);
    }

    function testVoteAndExecute() public {
        // Create proposal
        vm.startPrank(member1);
        dao.createProposal("New idea", 3);
        vm.stopPrank();

        // Vote "for"
        vm.startPrank(member1);
        dao.voteOnProposal(1, true);
        vm.stopPrank();

        vm.startPrank(member2);
        dao.voteOnProposal(1, true);
        vm.stopPrank();

        // Move time forward to simulate voting period end
        vm.warp(block.timestamp + 7 days);

        // Execute
        vm.startPrank(member1);
        dao.executeProposal(1);
        vm.stopPrank();

        (, , , uint votesFor, uint votesAgainst, , , bool executed) = dao
            .proposals(0);
        assertTrue(executed);
        assertGt(votesFor, votesAgainst);
    }

    function testCannotVoteTwice() public {
        vm.startPrank(member1);
        dao.createProposal("Test double vote", 3);
        dao.voteOnProposal(1, true);
        vm.expectRevert(); // Expect revert if tries to vote again
        dao.voteOnProposal(1, true);
        vm.stopPrank();
    }

    function testDonationReception() public {
        // Send ether to DAO
        vm.deal(outsider, 1 ether);
        vm.prank(outsider);
        (bool sent, ) = address(dao).call{value: 1 ether}("");
        require(sent, "Send failed");

        assertEq(address(dao).balance, 1 ether);
    }
}
