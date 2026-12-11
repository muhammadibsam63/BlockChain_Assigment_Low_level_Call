// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import {LowLevelCall} from "../src/LowLevelCall.sol";
import {CallReceiver} from "../src/CallReceiver.sol";
import {CallExamples} from "../src/CallExamples.sol";

/// @notice Deploys all educational example contracts.
contract Deploy is Script {
    function run()
        external
        returns (LowLevelCall wallet, CallReceiver receiver, CallExamples examples)
    {
        uint256 deployerKey = vm.envUint("PRIVATE_KEY");
        address initialOwner = vm.addr(deployerKey);

        vm.startBroadcast(deployerKey);
        wallet = new LowLevelCall(initialOwner);
        receiver = new CallReceiver();
        examples = new CallExamples();
        vm.stopBroadcast();

        console2.log("LowLevelCall:", address(wallet));
        console2.log("CallReceiver:", address(receiver));
        console2.log("CallExamples:", address(examples));
    }
}
