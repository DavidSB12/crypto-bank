// SPDX-License-Identifier: LGPL-3.0-only

pragma solidity 0.8.24;

import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

contract CryptoBank is ReentrancyGuard {

    enum TransactionType { DEPOSIT, WITHDRAWAL, INTEREST }

    struct Transaction {
        uint256 amount;
        uint256 timestamp;
        TransactionType transactionType;
    }

    //state variables
    uint256 public maxBalance;
    uint256 public minDeposit;
    uint256 public interestRateBps;
    address public admin;
    mapping(address => uint256) private userBalance;
    mapping(address => Transaction[]) private userHistory;
    mapping(address => uint256) private lastDepositTimestamp;



    //custom errors
    error CryptoBank__NotAdmin();
    error CryptoBank__MaxBalanceReached();
    error CryptoBank__InsufficientBalance();
    error CryptoBank__TransferFailed();
    error CryptoBank__MinDepositRequired();
    error CryptoBank__NoInterestAccrued();
    

    //modifiers
    modifier checkAdmin() {
        if(msg.sender != admin) revert CryptoBank__NotAdmin();
        _;
    }

    //events
    event EtherDeposit(address user_, uint256 etherAmount_);
    event EtherWithdraw(address user_, uint256 etherAmount_);
    event InterestClaimed(address user_, uint256 interest_ );


    constructor(uint256 maxBalance_, uint256 minDeposit_,address admin_, uint256 interestRateBps_) {
        maxBalance = maxBalance_;
        minDeposit = minDeposit_;
        admin = admin_;
        interestRateBps = interestRateBps_;
    }

    //Get balance
    function getMyBalance() external view returns(uint256)  {
        return userBalance[msg.sender];
    }

    //Get history
    function getMyHistory() external view returns (Transaction[] memory) {
        return userHistory[msg.sender];     
    }

    //Calculate interests
    function calculateInterests(address user_) public view returns (uint256) {
        if(userBalance[user_] == 0) return 0;
        
        uint256 timeElapsed = block.timestamp - lastDepositTimestamp[user_];

        return (userBalance[user_] * interestRateBps * timeElapsed) / (10_000 * 365 days);
    }
    

    //Deposit
    function depositEther() external payable {
        if(msg.value < minDeposit) revert CryptoBank__MinDepositRequired();
        if(userBalance[msg.sender] + msg.value > maxBalance) revert CryptoBank__MaxBalanceReached();

        userBalance[msg.sender] += msg.value;
        lastDepositTimestamp[msg.sender] = block.timestamp;
        userHistory[msg.sender].push(Transaction({
            amount: msg.value,
            timestamp: block.timestamp,
            transactionType: TransactionType.DEPOSIT
        }));

        emit EtherDeposit(msg.sender, msg.value);
    }

    //Withdraw
    function withdrawEther(uint256 amount_) external nonReentrant {
        if(amount_ > userBalance[msg.sender]) revert CryptoBank__InsufficientBalance();

        //Update state
        userBalance[msg.sender] -= amount_; 
        userHistory[msg.sender].push(Transaction({
            amount: amount_,
            timestamp: block.timestamp,
            transactionType: TransactionType.WITHDRAWAL
        }));

        //Transfer Ether
        (bool success,) = msg.sender.call{value: amount_}("");
        if(!success) revert CryptoBank__TransferFailed();

        //Emit event
        emit EtherWithdraw(msg.sender, amount_);
    }

    //Claim interests
    function claimInterest() external nonReentrant {
        uint256 interest = calculateInterests(msg.sender);
        if(interest == 0) revert CryptoBank__NoInterestAccrued();

        lastDepositTimestamp[msg.sender] = block.timestamp;
        userHistory[msg.sender].push(Transaction({
            amount: interest,
            timestamp: block.timestamp,
            transactionType: TransactionType.INTEREST
        }));

        (bool success,) = msg.sender.call{value: interest}("");
        if(!success) revert CryptoBank__TransferFailed();

        emit InterestClaimed(msg.sender, interest);
    }

    function modifyMaxBalance(uint256 newMaxBalance_) external checkAdmin() {
        maxBalance = newMaxBalance_;
    }

    function modifyMinDeposit(uint256 newMinDeposit_) external checkAdmin() {
        minDeposit = newMinDeposit_;
    }

    function fundContract() external payable checkAdmin {}

    function modifyInterestRate(uint256 newRateBps_) external checkAdmin {
        interestRateBps = newRateBps_;
    }
}