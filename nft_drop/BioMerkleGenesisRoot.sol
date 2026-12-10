// SPDX-License-Identifier: MIT OR Apache-2.0
pragma solidity ^0.8.24;

/// @title BioMerkleGenesisRoot (LadbotOneLads / BioMerkleOracle)
/// @notice Immutable 8-Leaf Merkle DAG Genesis Mint Roothash (#0001)
contract BioMerkleGenesisRoot {
    string public constant name = "BioMerkleOracle Genesis Root";
    string public constant symbol = "BMGR";
    uint256 public constant TOKEN_ID = 1;

    bytes32 public constant LEAF_0_BASE_SEED_3N7      = 0x0e0a311f57c8f26550642e9c70affc7da42f4572c8bce64e1353f556bed88011;
    bytes32 public constant LEAF_1_CHON72_ROOTHASH    = 0xe9463c075fda528568b85564abf32ca56f5ef08c21f67e345f71c2a758d0799c;
    bytes32 public constant LEAF_2_ALIGNED_72X14      = 0xa730caad0b3b0e17306cb8c65758f916e8019933b9f0d8f5abece88fe81c8b56;
    bytes32 public constant LEAF_3_WUSHU_720_ROOT     = 0xeb232443314b949c12a094adf015640c96a74099a9737127e7203b45bc0c6edd;
    bytes32 public constant LEAF_4_BFT_520_ROOT       = 0x3b3042b8176add7e920cad20dfe22e7c83103334ada3154ba5be80e5c799ef44;
    bytes32 public constant LEAF_5_EVM256_STATE_ROOT  = 0x3063cdedc7d09b4ca3f485f8395ee909db9ad9c725b5f83aa06df9115cfdbf9a;
    bytes32 public constant LEAF_6_XYO_17SAT_ROOT     = 0xffa5c1661422f39cebbb20cdd9c1bd9b418bd7a0f9d66c27cbfbafa9d8a898aa;
    bytes32 public constant LEAF_7_XYO_TRINITY_PX     = 0xbb82ff4a21cb660ffeed62725b9541bb0c048da374d871e32dfce601731f03c6;

    bytes32 public constant GENESIS_MINT_ROOTHASH     = 0xece7d5acd361c226fac6f9b3b1138a7fa965eecc7c3d83ba6d5bde627811bc3e;

    mapping(uint256 => address) private _owners;
    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event GenesisRootMinted(uint256 indexed tokenId, bytes32 indexed genesisMintRoothash, address indexed minter);

    constructor() {
        _owners[TOKEN_ID] = msg.sender;
        emit Transfer(address(0), msg.sender, TOKEN_ID);
        emit GenesisRootMinted(TOKEN_ID, GENESIS_MINT_ROOTHASH, msg.sender);
    }

    function ownerOf(uint256 tokenId) external view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "Nonexistent token");
        return owner;
    }
}