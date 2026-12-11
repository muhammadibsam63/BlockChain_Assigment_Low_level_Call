// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Test} from "forge-std/Test.sol";
import {LowLevelCall} from "../src/LowLevelCall.sol";
import {CallReceiver} from "../src/CallReceiver.sol";
import {CallExamples} from "../src/CallExamples.sol";

contract CallSecurityTest is Test {
    LowLevelCall internal wallet;
    address internal owner = makeAddr("owner");
    address internal attacker = makeAddr("attacker");

    function setUp() public {
        wallet = new LowLevelCall(owner);
        vm.deal(address(wallet), 5 ether);
    }

    function test_Constructor_RejectsZeroOwner() public {
        vm.expectRevert(LowLevelCall.LowLevelCall__ZeroAddress.selector);
        new LowLevelCall(address(0));
    }

    function test_ApprovalCanBeRevoked() public {
        CallReceiver receiver = new CallReceiver();
        vm.startPrank(owner);
        wallet.setTargetApproval(address(receiver), true);
        wallet.setTargetApproval(address(receiver), false);
        vm.stopPrank();

        vm.prank(owner);
        vm.expectRevert(
            abi.encodeWithSelector(
                LowLevelCall.LowLevelCall__TargetNotApproved.selector, address(receiver)
            )
        );
        wallet.callTarget(address(receiver), 0, "");
    }

    function test_CallExamples_ZeroAddressRejected() public {
        CallExamples examples = new CallExamples();
        vm.expectRevert(CallExamples.CallExamples__ZeroAddress.selector);
        examples.callWithSignature(address(0), 1);
    }

    function test_CallExamples_SignatureAndEncodeCallAgree() public {
        CallExamples examples = new CallExamples();
        CallReceiver receiver = new CallReceiver();
        examples.callWithSignature(address(receiver), 11);
        assertEq(receiver.storedValue(), 11);
        examples.callWithEncodeCall(address(receiver), 22);
        assertEq(receiver.storedValue(), 22);
    }

    function test_CallExamples_ReadValueAndPair() public {
        CallExamples examples = new CallExamples();
        CallReceiver receiver = new CallReceiver();
        receiver.setValue(9);
        assertEq(examples.readValue(address(receiver)), 9);
        (uint256 sum, string memory label) = examples.readPair(address(receiver), 3, 4);
        assertEq(sum, 7);
        assertEq(label, "sum");
    }

    function test_CallExamples_ForwardValue() public {
        CallExamples examples = new CallExamples();
        CallReceiver receiver = new CallReceiver();
        vm.deal(attacker, 1 ether);
        vm.prank(attacker);
        examples.forwardValue{value: 0.3 ether}(payable(address(receiver)));
        assertEq(address(receiver).balance, 0.3 ether);
    }

    function test_CallExamples_ForwardValue_FailsOnRejection() public {
        CallExamples examples = new CallExamples();
        vm.deal(attacker, 1 ether);
        RejectingContract rejector = new RejectingContract();
        vm.prank(attacker);
        vm.expectRevert();
        examples.forwardValue{value: 0.3 ether}(payable(address(rejector)));
    }

    function testFuzz_CallExamples_SetValueRoundTrip(uint256 value) public {
        CallExamples examples = new CallExamples();
        CallReceiver receiver = new CallReceiver();
        examples.callWithEncodeCall(address(receiver), value);
        assertEq(examples.readValue(address(receiver)), value);
    }

    function testFuzz_LowLevelCall_UnauthorizedAlwaysReverts(address caller) public {
        vm.assume(caller != owner);
        vm.prank(caller);
        vm.expectRevert(
            abi.encodeWithSelector(LowLevelCall.LowLevelCall__NotOwner.selector, caller)
        );
        wallet.withdraw();
    }
}

contract RejectingContract {}
