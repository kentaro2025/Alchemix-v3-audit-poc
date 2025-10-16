// SPDX-License-Identifier: MIT
pragma solidity 0.8.28;

import "forge-std/Test.sol";
import "../src/AlchemistTokenVault.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract AlchemistTokenVaultUSDCTest is Test {
    AlchemistTokenVault vault;
    IERC20 usdc;

    address depositor = address(0xBEEF);
    address recipient = address(0xCAFE);

    uint256 constant DEPOSIT = 1_000_000; // 1 USDC (6 decimals)

    event Deposited(address indexed from, uint256 amount);
    event Withdrawn(address indexed to, uint256 amount);

    function setUp() public {
        // Mainnet USDC
        usdc = IERC20(0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48);

        // Forked chain: impersonate an account with USDC
        vm.createSelectFork(vm.rpcUrl("mainnet"), 23_000_000); // replace block number as needed

        // Impersonate depositor with USDC balance
        vm.deal(depositor, 1 ether); // give ETH for gas
        vm.startPrank(depositor);

        // Deploy vault, make the test contract owner
        vault = new AlchemistTokenVault(address(usdc), address(this), address(this));

        vm.stopPrank();
    }

    function testDepositUSDC() public {
        vm.startPrank(depositor);

        // Approve vault
        usdc.approve(address(vault), DEPOSIT);

        // Expect event
        vm.expectEmit(true, true, false, true);
        emit Deposited(depositor, DEPOSIT);

        // Deposit
        vault.deposit(DEPOSIT);

        // Check vault balance
        uint256 vaultBalance = usdc.balanceOf(address(vault));
        assertEq(vaultBalance, DEPOSIT, "Vault should hold deposited USDC");

        vm.stopPrank();
    }

    function testWithdrawUSDC() public {
        // First deposit as setup
        vm.startPrank(depositor);
        usdc.approve(address(vault), DEPOSIT);
        vault.deposit(DEPOSIT);
        vm.stopPrank();

        // Withdraw as owner (authorized)
        vm.startPrank(address(this));
        vm.expectEmit(true, true, false, true);
        emit Withdrawn(recipient, DEPOSIT);

        vault.withdraw(recipient, DEPOSIT);

        // Verify recipient received USDC
        uint256 received = usdc.balanceOf(recipient);
        assertEq(received, DEPOSIT, "Recipient should receive USDC");

        vm.stopPrank();
    }
}
