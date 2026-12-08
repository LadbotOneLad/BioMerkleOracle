// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title RobDoeGenesisMint
 * @notice Sovereign ERC-721 Genesis Deed Contract anchoring RobDoe Pty Ltd,
 *         robdoe.com, robertdoe.pw, and aiagency101.xyo with immutable Merkle
 *         and SHA-256 attestation roots. Zero external dependencies.
 */
contract RobDoeGenesisMint {
    string public constant name = "RobDoe Sovereign Genesis Deed";
    string public constant symbol = "RDOEG";

    address public immutable sovereignAuthority;
    bytes32 public immutable genesisMerkleRoot;
    bytes32 public immutable authorityBridgeRoot;
    uint256 public immutable genesisTimestamp;

    uint256 public totalSupply;
    uint256 public constant MAX_GENESIS_SUPPLY = 54; // Tetracontatetrad Mesh Cap

    struct GenesisDeed {
        string domainAsset;
        bytes32 deedSealHash;
        string tokenURI;
        uint256 mintedAt;
        bool sealed;
    }

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    mapping(uint256 => GenesisDeed) public genesisDeeds;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event GenesisDeedMinted(
        uint256 indexed tokenId,
        address indexed to,
        string domainAsset,
        bytes32 deedSealHash
    );

    modifier onlyAuthority() {
        require(msg.sender == sovereignAuthority, "NOT_SOVEREIGN_AUTHORITY");
        _;
    }

    constructor(bytes32 _genesisMerkleRoot, bytes32 _authorityBridgeRoot) {
        sovereignAuthority = msg.sender;
        genesisMerkleRoot = _genesisMerkleRoot;
        authorityBridgeRoot = _authorityBridgeRoot;
        genesisTimestamp = block.timestamp;
    }

    function balanceOf(address owner) public view returns (uint256) {
        require(owner != address(0), "ZERO_ADDRESS");
        return _balances[owner];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address owner = _owners[tokenId];
        require(owner != address(0), "TOKEN_NOT_MINTED");
        return owner;
    }

    function tokenURI(uint256 tokenId) public view returns (string memory) {
        require(_owners[tokenId] != address(0), "TOKEN_NOT_MINTED");
        return genesisDeeds[tokenId].tokenURI;
    }

    function approve(address to, uint256 tokenId) public {
        address owner = ownerOf(tokenId);
        require(to != owner, "APPROVAL_TO_CURRENT_OWNER");
        require(
            msg.sender == owner || isApprovedForAll(owner, msg.sender),
            "NOT_AUTHORIZED"
        );
        _tokenApprovals[tokenId] = to;
        emit Approval(owner, to, tokenId);
    }

    function getApproved(uint256 tokenId) public view returns (address) {
        require(_owners[tokenId] != address(0), "TOKEN_NOT_MINTED");
        return _tokenApprovals[tokenId];
    }

    function setApprovalForAll(address operator, bool approved) public {
        require(operator != msg.sender, "APPROVE_TO_CALLER");
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address owner, address operator) public view returns (bool) {
        return _operatorApprovals[owner][operator];
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isApprovedOrOwner(msg.sender, tokenId), "NOT_APPROVED_OR_OWNER");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) public {
        transferFrom(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory) public {
        transferFrom(from, to, tokenId);
    }

    /**
     * @notice Mints a sovereign Genesis RWA Deed NFT bound to a verified domain & SHA-256 seal.
     */
    function mintGenesisDeed(
        address to,
        string calldata domainAsset,
        bytes32 deedSealHash,
        string calldata uri
    ) external onlyAuthority returns (uint256 tokenId) {
        require(to != address(0), "MINT_TO_ZERO_ADDRESS");
        require(totalSupply < MAX_GENESIS_SUPPLY, "MAX_GENESIS_SUPPLY_REACHED");

        tokenId = ++totalSupply;
        _balances[to] += 1;
        _owners[tokenId] = to;

        genesisDeeds[tokenId] = GenesisDeed({
            domainAsset: domainAsset,
            deedSealHash: deedSealHash,
            tokenURI: uri,
            mintedAt: block.timestamp,
            sealed: true
        });

        emit Transfer(address(0), to, tokenId);
        emit GenesisDeedMinted(tokenId, to, domainAsset, deedSealHash);
    }

    function _isApprovedOrOwner(address spender, uint256 tokenId) internal view returns (bool) {
        address owner = ownerOf(tokenId);
        return (spender == owner || getApproved(tokenId) == spender || isApprovedForAll(owner, spender));
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        require(ownerOf(tokenId) == from, "TRANSFER_FROM_INCORRECT_OWNER");
        require(to != address(0), "TRANSFER_TO_ZERO_ADDRESS");

        delete _tokenApprovals[tokenId];
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;

        emit Transfer(from, to, tokenId);
    }
}