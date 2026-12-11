// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title CallExamples
/// @notice Educational examples of ABI encoding, call(), and return-data decoding.
contract CallExamples {
    error CallExamples__ZeroAddress();
    error CallExamples__CallFailed(bytes returnData);

    /// @notice Demonstrates abi.encodeWithSignature().
    function callWithSignature(address target, uint256 newValue) external returns (bool) {
        if (target == address(0)) revert CallExamples__ZeroAddress();
        bytes memory data = abi.encodeWithSignature("setValue(uint256)", newValue);
        (bool success, bytes memory ret) = target.call(data);
        if (!success) revert CallExamples__CallFailed(ret);
        return success;
    }

    /// @notice Demonstrates compile-time checked abi.encodeCall().
    function callWithEncodeCall(address target, uint256 newValue) external returns (bool) {
        if (target == address(0)) revert CallExamples__ZeroAddress();
        bytes memory data = abi.encodeCall(ICallReceiverSetter.setValue, (newValue));
        (bool success, bytes memory ret) = target.call(data);
        if (!success) revert CallExamples__CallFailed(ret);
        return success;
    }

    /// @notice Demonstrates decoding a single return value.
    function readValue(address target) external view returns (uint256) {
        if (target == address(0)) revert CallExamples__ZeroAddress();
        (bool success, bytes memory ret) =
            target.staticcall(abi.encodeCall(ICallReceiverGetter.getValue, ()));
        if (!success) revert CallExamples__CallFailed(ret);
        return abi.decode(ret, (uint256));
    }

    /// @notice Demonstrates decoding multiple return values.
    function readPair(address target, uint256 a, uint256 b)
        external
        view
        returns (uint256 sum, string memory label)
    {
        if (target == address(0)) revert CallExamples__ZeroAddress();
        (bool success, bytes memory ret) =
            target.staticcall(abi.encodeCall(ICallReceiverGetter.getPair, (a, b)));
        if (!success) revert CallExamples__CallFailed(ret);
        (sum, label) = abi.decode(ret, (uint256, string));
    }

    /// @notice Demonstrates forwarding ETH with call().
    function forwardValue(address payable target) external payable returns (bool) {
        if (target == address(0)) revert CallExamples__ZeroAddress();
        (bool success, bytes memory ret) = target.call{value: msg.value}("");
        if (!success) revert CallExamples__CallFailed(ret);
        return success;
    }
}

interface ICallReceiverSetter {
    function setValue(uint256 newValue) external;
}

interface ICallReceiverGetter {
    function getValue() external view returns (uint256);
    function getPair(uint256 a, uint256 b) external pure returns (uint256, string memory);
}
