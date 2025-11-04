// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

contract UnicDao {
    // Event to emit for receiving payments into the contract
    event DonationReceived(address sender, uint amount);
    // Event to emit when new proposal is created
    event ProposalCreated(
        uint id,
        string description,
        address creator,
        uint deadline
    );
    // Event to emit when a proposal is voted on
    event VotedOnProposal(uint proposalId, address voter);
    // Event to emit when proposal has been marked as executed
    event ProposalExecuted(uint proposalId);
    // Event to emit when new member join the DAO
    event MemberJoined(address member);

    // function for receiving ETH into the contract
    receive() external payable {
        emit DonationReceived(msg.sender, msg.value);
    }
    
    fallback() external payable {
        emit DonationReceived(msg.sender, msg.value);
    }

    // Function to get the balance of the contract
    function getBalance() public view returns (uint) {
        return address(this).balance;
    }

    // Mapping for assigning an address as a DAO member
    mapping(address => bool) public isMember;

    // Mapping for assigning if an address has voted or not
    mapping(uint => mapping(address => bool)) public hasVoted;

    // function to call for joining the DAO
    function joinDAO() public {
        require(!isMember[msg.sender], "You are already a member of this DAO");

        isMember[msg.sender] = true;

        emit MemberJoined(msg.sender);
    }

    // Modifier for ensuring only member of the DAO can perform some operation
    modifier OnlyMember() {
        require(
            isMember[msg.sender] == true,
            "Only DAO members can perform this operation"
        );
        _;
    }

    // Struct to define the proposal data structure
    struct Proposal {
        uint id;
        string description;
        address creator;
        uint votes;
        uint voteAgainst;
        uint createdAt;
        uint deadline;
        bool executed;
    }

    // Array to store all the proposals
    Proposal[] public proposals;

    // Variable that holds the proposal id increment
    uint private nextProposalId;

    // Function to create a new proposal
    function createProposal(
        string memory _description,
        uint _deadlineInDays
    ) public OnlyMember {
        require(_deadlineInDays > 0, "Deadline must be greater than 0");

        nextProposalId += 1;

        // Temporary variable for new proposal data
        Proposal memory newProposal = Proposal({
            id: nextProposalId,
            description: _description,
            creator: msg.sender,
            votes: 0,
            voteAgainst: 0,
            createdAt: block.timestamp,
            deadline: block.timestamp + _deadlineInDays * 1 days,
            executed: false
        });

        // Adding the new proposal to the proposal array
        proposals.push(newProposal);

        // Broadcast the even that new proposal was created
        emit ProposalCreated(
            nextProposalId,
            _description,
            msg.sender,
            newProposal.deadline
        );
    }

    // Function to get all the proposals that has been created either active or not
    function getAllProposals() public view returns (Proposal[] memory) {
        return proposals;
    }

    // Function to get only the active proposals
    function getActiveProposals() public view returns (Proposal[] memory) {
        uint count = 0;
        for (uint i = 0; i < proposals.length; i++) {
            if (
                !proposals[i].executed &&
                block.timestamp < proposals[i].deadline
            ) {
                count++;
            }
        }
        // New variable to temporary save the active proposals
        Proposal[] memory activeProposals = new Proposal[](count);

        // Looping through the proposal array to get those that are active
        uint index = 0;
        for (uint i = 0; i < proposals.length; i++) {
            if (
                !proposals[i].executed &&
                block.timestamp < proposals[i].deadline
            ) {
                activeProposals[index] = proposals[i];
                index++;
            }
        }

        return activeProposals;
    }

    // Function to get the proposal status, it executed or not, returns a boolean value, true ot false
    function getProposalStatus(uint _proposalId) public view returns (bool) {
        // Returns true or false if the proposal has been executed or not
        return proposals[_proposalId - 1].executed;
    }

    // Function that allows voting on a proposal
    function voteOnProposal(uint _proposalId, bool _support) public OnlyMember {
        // Require that the proposal id specified must not be out of range
        require(
            _proposalId > 0 && _proposalId <= proposals.length,
            "Invalid proposal Id"
        );
        // Confirm that the proposal is sill within its deadline
        require(
            block.timestamp < proposals[_proposalId - 1].deadline,
            "The deadline has passed for this proposal"
        );
        // Confirm that the user has not previously voted
        require(
            hasVoted[_proposalId - 1][msg.sender] == false,
            "You have already voted"
        );

        // Check to see if the user vote for or against the proposal
        if (_support) {
            proposals[_proposalId - 1].votes += 1;
        } else {
            proposals[_proposalId - 1].voteAgainst += 1;
        }

        // Update that the user has voted
        hasVoted[_proposalId - 1][msg.sender] = true;

        // Broadcast the information that the user has voted
        emit VotedOnProposal(_proposalId, msg.sender);
    }

    // Function to mark proposals as executed
    function executeProposal(uint _proposalId) public OnlyMember {
        // Require that the proposal id specified must not be out of range
        require(
            _proposalId > 0 && _proposalId <= proposals.length,
            "Invalid proposal Id"
        );

        // Extract the proposal object from the proposals array
        Proposal storage proposal = proposals[_proposalId - 1];

        // Check to confirm that the deadline for the proposal has passed
        require(
            block.timestamp > proposal.deadline,
            "The voting deadline has not passed for this proposal"
        );
        // Confirm if the proposal is already executed
        require(!proposal.executed, "This proposal is already executed");

        // Check if the vote for is more than vote against
        if (proposal.votes > proposal.voteAgainst) {
            proposal.executed = true;
            // Broadcast data of executed proposal
            emit ProposalExecuted(_proposalId);
        }
    }
}
