// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;
contract BioMerkleERC1155 {
    bytes32 public constant MULTI_ORACLE_MERKLE_ROOT = 0xa763ed27ec130e22dd9f095d571b821c4a640b8e871407e5f3463e6901e764aa;
    bytes32 public constant AIRBENDER_3D_NFT_ROOT    = 0x09894b4e4bf5436b0e87c67d09a3502d84734a948535d07d18b6d539926e993f;
    bytes32 public constant SAT9_AU_NOHEMI_ROOT      = 0x932ae34e55c39a5923ce737f99ff85bddd11f7c430ab47fb35736deb6379999a;
    uint256 public constant EDITION_AIRBENDER_3D = 1001;
    uint256 public constant EDITION_SAT9_ORBITAL = 1002;
    uint256 public constant EDITION_13MS_MASTERY = 1003;
    address public constant TRINITY_PRIMARY = 0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018;
    string public uri = "ipfs://QmVNmhpRGUP922vyfovq6pmZk5Pgreo5j8Ce6gjEZ1ecBi/{id}.json";
    mapping(uint256 => mapping(address => uint256)) public balanceOf;
    mapping(address => mapping(address => bool)) public isApprovedForAll;
    event TransferSingle(address indexed operator, address indexed from, address indexed to, uint256 id, uint256 value);
    event ApprovalForAll(address indexed account, address indexed operator, bool approved);
    constructor() {
        _mint(TRINITY_PRIMARY, EDITION_AIRBENDER_3D, 108);
        _mint(TRINITY_PRIMARY, EDITION_SAT9_ORBITAL, 72);
        _mint(TRINITY_PRIMARY, EDITION_13MS_MASTERY, 144);
    }
    function setApprovalForAll(address operator, bool approved) external {
        isApprovedForAll[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }
    function safeTransferFrom(address from, address to, uint256 id, uint256 amount, bytes calldata) external {
        require(from == msg.sender || isApprovedForAll[from][msg.sender], "NOT_AUTHORIZED");
        require(balanceOf[id][from] >= amount, "INSUFFICIENT_EDITION_BALANCE");
        unchecked { balanceOf[id][from] -= amount; balanceOf[id][to] += amount; }
        emit TransferSingle(msg.sender, from, to, id, amount);
    }
    function _mint(address to, uint256 id, uint256 amount) internal {
        balanceOf[id][to] += amount;
        emit TransferSingle(msg.sender, address(0), to, id, amount);
    }
}