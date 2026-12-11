// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title CallReceiver
/// @notice Target contract used to exercise ETH reception, fallback routing,
///         payable and non-payable functions, encoded return data, and reverts.
contract CallReceiver {
    error CallReceiver__Intentional(string reason);

    event Received(address indexed sender, uint256 amount);
    event FallbackCalled(address indexed sender, bytes data, uint256 amount);
    event PaymentAccepted(address indexed sender, uint256 amount);

    uint256 public storedValue;
    uint256 public totalPayments;

    /// @notice Accepts plain ETH transfers (empty calldata).
    receive() external payable {
        emit Received(msg.sender, msg.value);
    }

    /// @notice Catches calls to unknown selectors and calls carrying data.
    fallback() external payable {
        emit FallbackCalled(msg.sender, msg.data, msg.value);
    }

    /// @notice Payable function that records the payment.
    function acceptPayment() external payable {
        totalPayments += msg.value;
        emit PaymentAccepted(msg.sender, msg.value);
    }

    /// @notice Non-payable setter. Sending ETH to it must fail.
    function setValue(uint256 newValue) external {
        storedValue = newValue;
    }

    /// @notice Returns a value, used to test return-data decoding.
    function getValue() external view returns (uint256) {
        return storedValue;
    }

    /// @notice Returns multiple encoded values.
    function getPair(uint256 a, uint256 b) external pure returns (uint256, string memory) {
        return (a + b, "sum");
    }

    /// @notice Always reverts with a custom error, for failure-path tests.
    function alwaysRevert() external pure {
        revert CallReceiver__Intentional("forced revert");
    }

    /// @notice Reverts with a plain string reason.
    function revertWithString() external pure {
        revert("plain revert");
    }
}
