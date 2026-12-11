// SPDX-License-Identifier: MIT
pragma solidity 0.8.24;

/// @title LowLevelCall
/// @notice A restricted, owner-controlled demonstration of low-level call().
/// @dev This is an educational example, not an audited production wallet.
contract LowLevelCall {
    error LowLevelCall__NotOwner(address caller);
    error LowLevelCall__ZeroAddress();
    error LowLevelCall__TargetNotApproved(address target);
    error LowLevelCall__EthTransferFailed(address to, uint256 amount);
    error LowLevelCall__CallFailed(address target, bytes returnData);
    error LowLevelCall__NoCodeAtTarget(address target);
    error LowLevelCall__Reentrancy();
    error LowLevelCall__InsufficientBalance(uint256 requested, uint256 available);

    event EthSent(address indexed to, uint256 amount);
    event EthReceived(address indexed from, uint256 amount);
    event CallExecuted(address indexed target, uint256 value, bool success, bytes returnData);
    event TargetApprovalUpdated(address indexed target, bool approved);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    address public owner;
    mapping(address target => bool approved) public approvedTargets;

    uint256 private _status;
    uint256 private constant _NOT_ENTERED = 1;
    uint256 private constant _ENTERED = 2;

    modifier onlyOwner() {
        if (msg.sender != owner) revert LowLevelCall__NotOwner(msg.sender);
        _;
    }

    modifier nonReentrant() {
        if (_status == _ENTERED) revert LowLevelCall__Reentrancy();
        _status = _ENTERED;
        _;
        _status = _NOT_ENTERED;
    }

    constructor(address initialOwner) {
        if (initialOwner == address(0)) revert LowLevelCall__ZeroAddress();
        owner = initialOwner;
        _status = _NOT_ENTERED;
        emit OwnershipTransferred(address(0), initialOwner);
    }

    receive() external payable {
        emit EthReceived(msg.sender, msg.value);
    }

    /// @notice Approves or revokes a target for callTarget().
    function setTargetApproval(address target, bool approved) external onlyOwner {
        if (target == address(0)) revert LowLevelCall__ZeroAddress();
        approvedTargets[target] = approved;
        emit TargetApprovalUpdated(target, approved);
    }

    /// @notice Sends ETH with call(), forwarding available gas under EIP-150.
    function sendEth(address payable to, uint256 amount) external onlyOwner nonReentrant {
        if (to == address(0)) revert LowLevelCall__ZeroAddress();
        uint256 available = address(this).balance;
        if (available < amount) {
            revert LowLevelCall__InsufficientBalance(amount, available);
        }

        (bool success,) = to.call{value: amount}("");
        if (!success) revert LowLevelCall__EthTransferFailed(to, amount);

        emit EthSent(to, amount);
    }

    /// @notice Calls an approved contract with ABI-encoded calldata.
    function callTarget(address target, uint256 value, bytes calldata data)
        external
        onlyOwner
        nonReentrant
        returns (bytes memory returnData)
    {
        if (target == address(0)) revert LowLevelCall__ZeroAddress();
        if (!approvedTargets[target]) revert LowLevelCall__TargetNotApproved(target);
        if (target.code.length == 0) revert LowLevelCall__NoCodeAtTarget(target);

        uint256 available = address(this).balance;
        if (available < value) {
            revert LowLevelCall__InsufficientBalance(value, available);
        }

        bool success;
        (success, returnData) = target.call{value: value}(data);

        emit CallExecuted(target, value, success, returnData);
        if (!success) revert LowLevelCall__CallFailed(target, returnData);
    }

    /// @notice Withdraws the full balance to the owner.
    function withdraw() external onlyOwner nonReentrant {
        uint256 amount = address(this).balance;
        (bool success,) = payable(owner).call{value: amount}("");
        if (!success) revert LowLevelCall__EthTransferFailed(owner, amount);
        emit EthSent(owner, amount);
    }
}
