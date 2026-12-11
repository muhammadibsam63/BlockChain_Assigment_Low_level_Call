// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {LowLevelCall} from "../src/LowLevelCall.sol";
import {CallReceiver} from "../src/CallReceiver.sol";

contract LowLevelCallTest is Test {
    LowLevelCall internal wallet;
    CallReceiver internal receiver;

    address internal owner = makeAddr("owner");
    address internal alice = makeAddr("alice");
    address internal attacker = makeAddr("attacker");

    event EthSent(address indexed to, uint256 amount);
    event CallExecuted(address indexed target, uint256 value, bool success, bytes returnData);

    function setUp() public {
        wallet = new LowLevelCall(owner);
        receiver = new CallReceiver();
        vm.deal(address(wallet), 10 ether);
        vm.deal(alice, 1 ether);
    }

    function test_SendEth_Succeeds() public {
        uint256 beforeBalance = alice.balance;
        vm.expectEmit(true, false, false, true, address(wallet));
        emit EthSent(alice, 1 ether);
        vm.prank(owner);
        wallet.sendEth(payable(alice), 1 ether);
        assertEq(alice.balance, beforeBalance + 1 ether);
        assertEq(address(wallet).balance, 9 ether);
    }

    function test_SendEth_RevertsWhenRecipientRejects() public {
        RejectingContract rejector = new RejectingContract();
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__EthTransferFailed.selector,
                address(rejector),
                1 ether
            )
        );
        wallet.sendEth(payable(address(rejector)), 1 ether);
        assertEq(address(wallet).balance, 10 ether);
    }

    function test_SendEth_RevertsOnInsufficientBalance() public {
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__InsufficientBalance.selector,
                11 ether,
                10 ether
            )
        );
        wallet.sendEth(payable(alice), 11 ether);
    }

    function test_SendEth_RevertsOnZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(LowLevelCall.LowLevelCall__ZeroAddress.selector);
        wallet.sendEth(payable(address(0)), 1 ether);
    }

    function test_SendEth_ZeroValueSucceeds() public {
        uint256 beforeBalance = alice.balance;
        vm.prank(owner);
        wallet.sendEth(payable(alice), 0);
        assertEq(alice.balance, beforeBalance);
    }

    function testFuzz_SendEth_CorrectBalances(uint96 amount) public {
        amount = uint96(bound(amount, 0, 10 ether));
        uint256 walletBefore = address(wallet).balance;
        uint256 aliceBefore = alice.balance;
        vm.prank(owner);
        wallet.sendEth(payable(alice), amount);
        assertEq(address(wallet).balance, walletBefore - amount);
        assertEq(alice.balance, aliceBefore + amount);
    }

    function test_SendEth_RevertsForNonOwner() public {
        vm.prank(attacker);
        vm.expectRevert(
            abi.encodeWithSelector(LowLevelCall.LowLevelCall__NotOwner.selector, attacker)
        );
        wallet.sendEth(payable(attacker), 1 ether);
    }

    function test_CallTarget_RevertsForNonOwner() public {
        vm.prank(attacker);
        vm.expectRevert(
            abi.encodeWithSelector(LowLevelCall.LowLevelCall__NotOwner.selector, attacker)
        );
        wallet.callTarget(address(receiver), 0, "");
    }

    function test_SetTargetApproval_RevertsForNonOwner() public {
        vm.prank(attacker);
        vm.expectRevert(
            abi.encodeWithSelector(LowLevelCall.LowLevelCall__NotOwner.selector, attacker)
        );
        wallet.setTargetApproval(address(receiver), true);
    }

    function test_CallTarget_EncodedSetValue() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        bytes memory data = abi.encodeCall(CallReceiver.setValue, (42));
        vm.prank(owner);
        wallet.callTarget(address(receiver), 0, data);
        assertEq(receiver.storedValue(), 42);
    }

    function test_CallTarget_DecodesReturnData() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        receiver.setValue(777);
        vm.prank(owner);
        bytes memory ret =
            wallet.callTarget(address(receiver), 0, abi.encodeCall(CallReceiver.getValue, ()));
        assertEq(abi.decode(ret, (uint256)), 777);
    }

    function test_CallTarget_ForwardsValueToPayable() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        vm.prank(owner);
        wallet.callTarget(
            address(receiver), 2 ether, abi.encodeCall(CallReceiver.acceptPayment, ())
        );
        assertEq(address(receiver).balance, 2 ether);
        assertEq(receiver.totalPayments(), 2 ether);
        assertEq(address(wallet).balance, 8 ether);
    }

    function test_CallTarget_NonPayableRejectsValue() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__CallFailed.selector, address(receiver), bytes("")
            )
        );
        wallet.callTarget(
            address(receiver), 1 ether, abi.encodeCall(CallReceiver.setValue, (1))
        );
    }

    function test_CallTarget_PropagatesRevert() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        bytes memory revertData = abi.encodeWithSelector(
            CallReceiver.CallReceiver__Intentional.selector, "forced revert"
        );
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__CallFailed.selector, address(receiver), revertData
            )
        );
        wallet.callTarget(address(receiver), 0, abi.encodeCall(CallReceiver.alwaysRevert, ()));
    }

    function test_CallTarget_EmitsEvent() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        bytes memory data = abi.encodeCall(CallReceiver.getValue, ());
        vm.expectEmit(true, false, false, true, address(wallet));
        emit CallExecuted(address(receiver), 0, true, abi.encode(uint256(0)));
        vm.prank(owner);
        wallet.callTarget(address(receiver), 0, data);
    }

    function test_CallTarget_RejectsUnapprovedTarget() public {
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__TargetNotApproved.selector, address(receiver)
            )
        );
        wallet.callTarget(address(receiver), 0, "");
    }

    function test_CallTarget_RejectsZeroAddress() public {
        vm.prank(owner);
        vm.expectRevert(LowLevelCall.LowLevelCall__ZeroAddress.selector);
        wallet.callTarget(address(0), 0, "");
    }

    function test_CallTarget_RejectsEoa() public {
        vm.prank(owner);
        wallet.setTargetApproval(alice, true);
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(LowLevelCall.LowLevelCall__NoCodeAtTarget.selector, alice)
        );
        wallet.callTarget(alice, 0, "");
    }

    function test_CallTarget_RejectsInsufficientValue() public {
        vm.prank(owner);
        wallet.setTargetApproval(address(receiver), true);
        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__InsufficientBalance.selector,
                50 ether,
                10 ether
            )
        );
        wallet.callTarget(address(receiver), 50 ether, "");
    }

    function test_WalletReceive_AcceptsEth() public {
        vm.expectEmit(true, false, false, true, address(wallet));
        emit LowLevelCall.EthReceived(alice, 1 ether);
        vm.prank(alice);
        (bool ok,) = address(wallet).call{value: 1 ether}("");
        assertTrue(ok);
    }

    function test_ReceiverReceive_AcceptsEth() public {
        vm.prank(alice);
        (bool ok,) = address(receiver).call{value: 0.5 ether}("");
        assertTrue(ok);
        assertEq(address(receiver).balance, 0.5 ether);
    }

    function test_ReceiverFallback_HandlesUnknownSelector() public {
        vm.prank(alice);
        (bool ok, bytes memory ret) =
            address(receiver).call{value: 0.1 ether}(abi.encodeWithSignature("doesNotExist()"));
        assertTrue(ok);
        assertEq(ret.length, 0);
        assertEq(address(receiver).balance, 0.1 ether);
    }

    function test_Reentrancy_BlocksReentrantSendEth() public {
        ReentrantAttacker attackerContract = new ReentrantAttacker(wallet);
        vm.prank(owner);
        vm.expectRevert();
        wallet.sendEth(payable(address(attackerContract)), 1 ether);
        assertEq(address(wallet).balance, 10 ether);
    }

    function test_Withdraw_SendsFullBalanceToOwner() public {
        uint256 beforeBalance = owner.balance;
        vm.prank(owner);
        wallet.withdraw();
        assertEq(owner.balance, beforeBalance + 10 ether);
        assertEq(address(wallet).balance, 0);
    }
}

contract RejectingContract {}

contract ReentrantAttacker {
    LowLevelCall public immutable target;

    constructor(LowLevelCall target_) {
        target = target_;
    }

    receive() external payable {
        target.sendEth(payable(address(this)), 0);
    }
}
