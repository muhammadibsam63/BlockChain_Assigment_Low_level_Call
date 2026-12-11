# Low-Level Call (`call()`) — Foundry Assignment

A Solidity + Foundry educational project demonstrating low-level `call()`:
ETH transfers, contract-to-contract calls, ABI encoding, return-data handling,
`receive()` and `fallback()`, and security considerations.

> **Educational project:** This code is an assignment example, not an audited
> production wallet. Review and test it before using it with valuable assets.

## Project contents

- `src/LowLevelCall.sol` — owner-restricted ETH transfer and approved-target calls.
- `src/CallReceiver.sol` — receiver with payable, non-payable, receive and fallback paths.
- `src/CallExamples.sol` — ABI encoding, return decoding and ETH forwarding examples.
- `test/` — unit, fuzz and security-oriented tests.
- `script/Deploy.s.sol` — deployment script.

## What is `call()`?

`call()` is a low-level EVM operation for invoking another address with raw
calldata and optionally sending ETH. It returns two values:

```solidity
(bool success, bytes memory returnData) = target.call{value: amount}(data);
```

- `success` indicates whether the external call completed successfully.
- `returnData` contains the returned ABI-encoded bytes, or revert data if the
  call failed.
- The caller is responsible for checking `success` and decoding returned data.

## `call()` vs `delegatecall()` vs `staticcall()`

| Operation | Code executed | Storage context | Sends ETH | State changes |
|---|---|---|---|---|
| `call()` | Target contract | Target | Yes | Target may change |
| `delegatecall()` | Target contract | Caller | No | Caller may change |
| `staticcall()` | Target contract | Target | No | Prohibited |

This project focuses on `call()`. `staticcall()` appears in read-only examples
to retrieve values. `delegatecall()` is explained for comparison, not used.

## ABI encoding

```solidity
bytes memory data = abi.encodeCall(CallReceiver.setValue, (42));
(bool success, bytes memory result) = target.call(data);
require(success, "External call failed");
```

`abi.encodeCall` checks the function pointer and argument types at compile time.
`abi.encodeWithSignature` accepts a string signature, so spelling and types
must be correct.

## ETH transfer

```solidity
(bool success,) = payable(recipient).call{value: amount}("");
if (!success) revert TransferFailed();
```

Unlike `transfer()` and `send()`, `call()` forwards available gas subject to
the EVM's gas-forwarding rules. This flexibility means the recipient can execute
code, so reentrancy must be considered.

## `receive()` and `fallback()`

- `receive()` is called for an empty-calldata ETH transfer when present.
- `fallback()` handles calls whose function selector does not match a function,
  and may also receive ETH if declared payable.

## Security considerations

- Always check the returned `success` boolean.
- Treat return and revert data as untrusted bytes.
- External calls transfer control to another contract and can enable reentrancy.
- Use Checks-Effects-Interactions and a reentrancy guard where appropriate.
- Avoid arbitrary user-controlled target/calldata execution.
- Validate addresses and restrict privileged operations.
- A target whitelist is only as trustworthy as the process used to approve targets.

The example `LowLevelCall` contract restricts target calls to the owner and to
explicitly approved contracts. It is still an educational demonstration, not
a substitute for a professional audit.

## Requirements

- Foundry (`forge`, `cast`, `anvil`)
- Git

Install Foundry using the official instructions:
https://getfoundry.sh/

## Install dependencies

```bash
forge install foundry-rs/forge-std
```

## Build and test

```bash
forge build
forge test -vvv
forge test --fuzz-runs 1000 -vvv
forge fmt --check
```

## Deploy

Create a local `.env` file (never commit it):

```bash
PRIVATE_KEY=0xYOUR_TESTNET_PRIVATE_KEY
```

Load the environment and deploy:

```bash
source .env
forge script script/Deploy.s.sol:Deploy \
  --rpc-url "$RPC_URL" \
  --broadcast
```

Set `RPC_URL` in your shell or `.env` before running the deployment command.
Use a test network and a test-only wallet. Never share private keys or seed phrases.

## Suggested learning workflow

1. Read `CallReceiver.sol` to understand `receive()` and `fallback()`.
2. Read `CallExamples.sol` for calldata encoding and return decoding.
3. Read `LowLevelCall.sol` for restricted external calls and ETH transfers.
4. Run the tests and inspect the assertions.
5. Change one example at a time and add a test for each change.

## License

MIT.
