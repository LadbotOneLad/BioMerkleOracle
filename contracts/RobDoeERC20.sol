// SPDX-License-Identifier: Apache-2.0
pragma solidity ^0.8.20;
contract RobDoeERC20 {
    string public constant name = "RobDoe Sovereign Kinetic";
    string public constant symbol = "ROBD";
    uint8 public constant decimals = 18;
    uint256 public totalSupply;
    bytes32 public constant MULTI_ORACLE_MERKLE_ROOT = 0xa763ed27ec130e22dd9f095d571b821c4a640b8e871407e5f3463e6901e764aa;
    string public constant DOMAIN_ANCHOR = "aiagency101.xyo";
    address public constant TRINITY_PRIMARY   = 0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018;
    address public constant TRINITY_SECONDARY = 0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD;
    address public constant TRINITY_BRIDGE    = 0x1AE2AF702063d304F8EBAC2153c91D79c62E381c;
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    constructor() {
        uint256 initialSupply = 100_000_000 * 10 ** uint256(decimals);
        totalSupply = initialSupply;
        balanceOf[TRINITY_PRIMARY]   = (initialSupply * 50) / 100;
        balanceOf[TRINITY_SECONDARY] = (initialSupply * 35) / 100;
        balanceOf[TRINITY_BRIDGE]    = (initialSupply * 15) / 100;
        emit Transfer(address(0), TRINITY_PRIMARY, balanceOf[TRINITY_PRIMARY]);
        emit Transfer(address(0), TRINITY_SECONDARY, balanceOf[TRINITY_SECONDARY]);
        emit Transfer(address(0), TRINITY_BRIDGE, balanceOf[TRINITY_BRIDGE]);
    }
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }
    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "INSUFFICIENT_BALANCE");
        unchecked { balanceOf[msg.sender] -= amount; balanceOf[to] += amount; }
        emit Transfer(msg.sender, to, amount);
        return true;
    }
}