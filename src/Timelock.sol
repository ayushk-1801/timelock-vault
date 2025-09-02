// SPDX-License-Identifier: Unlicense
pragma solidity ^0.8.13;

contract TimelockVault {
    struct Vault {
        uint256 balance;
        address beneficiary;
        uint256 lockTime;
        uint256 unlockTime;
        bool exists;
    }

    mapping(address => Vault[]) private vaults;

    event Deposited(
        address indexed owner,
        uint256 indexed index,
        address indexed beneficiary,
        uint256 amount,
        uint256 unlockTime
    );
    event AdditionalDeposit(
        address indexed owner,
        uint256 indexed index,
        uint256 amount
    );
    event Withdrawn(
        address indexed owner,
        uint256 indexed index,
        address indexed beneficiary,
        uint256 amount
    );
    event Claimed(
        address indexed owner,
        uint256 indexed index,
        address indexed beneficiary,
        uint256 amount
    );

    function deposit(
        address beneficiary,
        uint256 lockDuration
    ) external payable {
        require(msg.value > 0, "Amount must be greater than zero");
        require(lockDuration > 0, "Lock duration must be greater than zero");
        require(beneficiary != address(0), "Invalid beneficiary");

        uint256 unlockAt = block.timestamp + lockDuration;

        vaults[msg.sender].push(
            Vault({
                balance: msg.value,
                beneficiary: beneficiary,
                lockTime: block.timestamp,
                unlockTime: unlockAt,
                exists: true
            })
        );

        uint256 index = vaults[msg.sender].length - 1;
        emit Deposited(msg.sender, index, beneficiary, msg.value, unlockAt);
    }

    function depositMore(uint256 index) external payable {
        require(index < vaults[msg.sender].length, "Invalid vault index");
        require(msg.value > 0, "Amount must be greater than zero");

        Vault storage v = vaults[msg.sender][index];
        require(v.exists, "Vault does not exist");

        v.balance += msg.value;

        emit AdditionalDeposit(msg.sender, index, msg.value);
    }

    function withdraw(uint256 index) external {
        require(index < vaults[msg.sender].length, "Invalid vault index");

        Vault storage v = vaults[msg.sender][index];
        require(v.exists, "Vault does not exist");
        require(v.balance > 0, "No balance to withdraw");
        require(block.timestamp >= v.unlockTime, "Vault is locked");

        uint256 amount = v.balance;
        address payable to = payable(v.beneficiary);

        v.balance = 0;
        v.exists = false;
        v.beneficiary = address(0);

        (bool sent, ) = to.call{value: amount}("");
        require(sent, "Transfer failed");

        emit Withdrawn(msg.sender, index, to, amount);
    }

    function claim(address owner, uint256 index) external {
        require(owner != address(0), "Invalid owner");
        require(index < vaults[owner].length, "Invalid vault index");

        Vault storage v = vaults[owner][index];
        require(v.exists, "Vault does not exist");
        require(v.balance > 0, "No balance to claim");
        require(block.timestamp >= v.unlockTime, "Vault is locked");
        require(v.beneficiary == msg.sender, "Not the beneficiary");

        uint256 amount = v.balance;
        v.balance = 0;
        v.exists = false;
        v.beneficiary = address(0);

        address payable to = payable(msg.sender);
        (bool sent, ) = to.call{value: amount}("");
        require(sent, "Transfer failed");

        emit Claimed(owner, index, msg.sender, amount);
    }

    function getVault(
        address owner,
        uint256 index
    )
        external
        view
        returns (
            uint256 balance,
            address beneficiary,
            uint256 lockTime,
            uint256 unlockTime,
            bool exists
        )
    {
        if (index >= vaults[owner].length) {
            return (0, address(0), 0, 0, false);
        }
        Vault storage v = vaults[owner][index];
        return (v.balance, v.beneficiary, v.lockTime, v.unlockTime, v.exists);
    }

    function getVaultCount(address owner) external view returns (uint256) {
        return vaults[owner].length;
    }

    function getVaultBalance(
        address owner,
        uint256 index
    ) external view returns (uint256) {
        if (index >= vaults[owner].length) {
            return 0;
        }
        return vaults[owner][index].balance;
    }

    function getVaultBeneficiary(
        address owner,
        uint256 index
    ) external view returns (address) {
        if (index >= vaults[owner].length) {
            return address(0);
        }
        return vaults[owner][index].beneficiary;
    }

    function getVaultLockTime(
        address owner,
        uint256 index
    ) external view returns (uint256) {
        if (index >= vaults[owner].length) {
            return 0;
        }
        return vaults[owner][index].lockTime;
    }

    function getVaultUnlockTime(
        address owner,
        uint256 index
    ) external view returns (uint256) {
        if (index >= vaults[owner].length) {
            return 0;
        }
        return vaults[owner][index].unlockTime;
    }

    function getVaultExists(
        address owner,
        uint256 index
    ) external view returns (bool) {
        if (index >= vaults[owner].length) {
            return false;
        }
        return vaults[owner][index].exists;
    }
}
