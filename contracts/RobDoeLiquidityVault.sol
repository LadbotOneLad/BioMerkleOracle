// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title RobDoeLiquidityToken (ERC-20)
 * @notice Fungible ERC-20 liquidity share minted exclusively by the RobDoe
 *         ERC-1155 Sovereign Vault when fractional RWA tranches are deposited.
 */
contract RobDoeLiquidityToken {
    string public constant name = "RobDoe Sovereign Liquidity";
    string public constant symbol = "RDOEL";
    uint8 public constant decimals = 18;

    uint256 public totalSupply;
    address public immutable vaultController;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);

    modifier onlyVault() {
        require(msg.sender == vaultController, "ONLY_VAULT_CONTROLLER");
        _;
    }

    constructor() {
        vaultController = msg.sender;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 allowed = allowance[from][msg.sender];
        if (allowed != type(uint256).max) {
            require(allowed >= amount, "INSUFFICIENT_ALLOWANCE");
            allowance[from][msg.sender] = allowed - amount;
        }
        _transfer(from, to, amount);
        return true;
    }

    function mint(address to, uint256 amount) external onlyVault {
        require(to != address(0), "ZERO_ADDRESS");
        totalSupply += amount;
        balanceOf[to] += amount;
        emit Transfer(address(0), to, amount);
    }

    function burn(address from, uint256 amount) external onlyVault {
        require(balanceOf[from] >= amount, "INSUFFICIENT_BALANCE");
        balanceOf[from] -= amount;
        totalSupply -= amount;
        emit Transfer(from, address(0), amount);
    }

    function _transfer(address from, address to, uint256 amount) internal {
        require(to != address(0), "ZERO_ADDRESS");
        require(balanceOf[from] >= amount, "INSUFFICIENT_BALANCE");
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        emit Transfer(from, to, amount);
    }
}

/**
 * @title RobDoeLiquidityVault (ERC-1155 + ERC-20 Fractional Bridge)
 * @notice Manages multi-class ERC-1155 RWA tranches (robdoe.com, robertdoe.pw,
 *         aiagency101.xyo) and converts fractional tranches into ERC-20 (RDOEL)
 *         for DEX liquidity pools and DeFi collateralization.
 */
contract RobDoeLiquidityVault {
    address public immutable sovereignAuthority;
    bytes32 public immutable genesisMerkleRoot;
    bytes32 public immutable authorityBridgeRoot;
    RobDoeLiquidityToken public immutable liquidityToken;

    // 1 ERC-1155 Fractional Unit (ID >= 2) = 1,000 RDOEL ERC-20 tokens
    uint256 public constant ERC20_UNITS_PER_TRANCHE = 1000 * 1e18;

    uint256 public constant TRANCHE_SOVEREIGN_DEED = 1;   // Non-fractional 1-of-1 RWA Deeds
    uint256 public constant TRANCHE_AGENCY_YIELD   = 2;   // Fractionalizable Agency Liquidity Units

    mapping(uint256 => mapping(address => uint256)) private _balances;
    mapping(address => mapping(address => bool)) private _operatorApprovals;
    mapping(uint256 => string) private _trancheURIs;
    mapping(uint256 => bytes32) public trancheSealHashes;

    event TransferSingle(
        address indexed operator,
        address indexed from,
        address indexed to,
        uint256 id,
        uint256 value
    );
    event ApprovalForAll(address indexed account, address indexed operator, bool approved);
    event URI(string value, uint256 indexed id);
    event FractionalizedToERC20(address indexed holder, uint256 indexed trancheId, uint256 trancheAmount, uint256 erc20Minted);
    event RedeemedFromERC20(address indexed holder, uint256 indexed trancheId, uint256 trancheAmount, uint256 erc20Burned);

    modifier onlyAuthority() {
        require(msg.sender == sovereignAuthority, "NOT_SOVEREIGN_AUTHORITY");
        _;
    }

    constructor(bytes32 _genesisMerkleRoot, bytes32 _authorityBridgeRoot) {
        sovereignAuthority = msg.sender;
        genesisMerkleRoot = _genesisMerkleRoot;
        authorityBridgeRoot = _authorityBridgeRoot;
        liquidityToken = new RobDoeLiquidityToken();
    }

    function uri(uint256 id) external view returns (string memory) {
        return _trancheURIs[id];
    }

    function balanceOf(address account, uint256 id) public view returns (uint256) {
        require(account != address(0), "ZERO_ADDRESS");
        return _balances[id][account];
    }

    function balanceOfBatch(address[] calldata accounts, uint256[] calldata ids)
        external
        view
        returns (uint256[] memory batchBalances)
    {
        require(accounts.length == ids.length, "LENGTH_MISMATCH");
        batchBalances = new uint256[](accounts.length);
        for (uint256 i = 0; i < accounts.length; ++i) {
            batchBalances[i] = balanceOf(accounts[i], ids[i]);
        }
    }

    function setApprovalForAll(address operator, bool approved) external {
        require(operator != msg.sender, "SELF_APPROVAL");
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function isApprovedForAll(address account, address operator) public view returns (bool) {
        return _operatorApprovals[account][operator];
    }

    function safeTransferFrom(
        address from,
        address to,
        uint256 id,
        uint256 amount,
        bytes calldata
    ) external {
        require(to != address(0), "ZERO_ADDRESS");
        require(from == msg.sender || isApprovedForAll(from, msg.sender), "NOT_AUTHORIZED");
        require(_balances[id][from] >= amount, "INSUFFICIENT_1155_BALANCE");

        _balances[id][from] -= amount;
        _balances[id][to] += amount;

        emit TransferSingle(msg.sender, from, to, id, amount);
    }

    /**
     * @notice Mints ERC-1155 tranches anchored to a SHA-256 Sovereign Deed Seal.
     */
    function mintTranche(
        address to,
        uint256 id,
        uint256 amount,
        bytes32 sealHash,
        string calldata metadataUri
    ) external onlyAuthority {
        require(to != address(0), "ZERO_ADDRESS");
        _balances[id][to] += amount;
        trancheSealHashes[id] = sealHash;
        if (bytes(metadataUri).length > 0) {
            _trancheURIs[id] = metadataUri;
            emit URI(metadataUri, id);
        }
        emit TransferSingle(msg.sender, address(0), to, id, amount);
    }

    /**
     * @notice Locks fractional ERC-1155 units (ID >= 2) into the vault and mints
     *         fungible ERC-20 (RDOEL) tokens for DEX liquidity pools.
     */
    function wrap1155ToERC20(uint256 id, uint256 trancheAmount) external {
        require(id >= TRANCHE_AGENCY_YIELD, "SOVEREIGN_DEED_NON_FRACTIONAL");
        require(trancheAmount > 0, "ZERO_AMOUNT");
        require(_balances[id][msg.sender] >= trancheAmount, "INSUFFICIENT_1155_BALANCE");

        _balances[id][msg.sender] -= trancheAmount;
        _balances[id][address(this)] += trancheAmount;

        uint256 erc20Out = trancheAmount * ERC20_UNITS_PER_TRANCHE;
        liquidityToken.mint(msg.sender, erc20Out);

        emit TransferSingle(msg.sender, msg.sender, address(this), id, trancheAmount);
        emit FractionalizedToERC20(msg.sender, id, trancheAmount, erc20Out);
    }

    /**
     * @notice Burns ERC-20 (RDOEL) tokens to unlock the underlying ERC-1155 tranche.
     */
    function unwrapERC20To1155(uint256 id, uint256 trancheAmount) external {
        require(id >= TRANCHE_AGENCY_YIELD, "SOVEREIGN_DEED_NON_FRACTIONAL");
        require(trancheAmount > 0, "ZERO_AMOUNT");
        require(_balances[id][address(this)] >= trancheAmount, "VAULT_INSUFFICIENT_RESERVE");

        uint256 erc20Required = trancheAmount * ERC20_UNITS_PER_TRANCHE;
        liquidityToken.burn(msg.sender, erc20Required);

        _balances[id][address(this)] -= trancheAmount;
        _balances[id][msg.sender] += trancheAmount;

        emit TransferSingle(msg.sender, address(this), msg.sender, id, trancheAmount);
        emit RedeemedFromERC20(msg.sender, id, trancheAmount, erc20Required);
    }
}