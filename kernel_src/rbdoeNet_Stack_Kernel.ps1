# rbdoeNet Kernel Stack Registry (MetaMask | OpenZeppelin | Kleros | Oasis.app)
$RbdoeNetKernel = [ordered]@{
    kernel_name    = "rbdoeNet-Sovereign-Kernel"
    operator       = "ROBDOE PTY TLD (aiagency101.xyo)"
    rpc_backbone   = "Infura / Multi-RPC Sovereign Routing"
    modules        = [ordered]@{
        MetaMask = [ordered]@{
            layer       = "Wallet & Transaction Signer"
            vaults      = @("0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018", "0xabf4e0A237E4632b1740fdBe118162aA33b4F5aD")
            status      = "ACTIVE"
        }
        OpenZeppelin = [ordered]@{
            layer       = "Contract Security, ERC-721/ERC-20 & MerkleProof Standard"
            contracts   = @("Sovereign21DomainRegistry", "Sovereign5DAsciiBirdNFT")
            status      = "ACTIVE"
        }
        Kleros = [ordered]@{
            layer       = "Decentralized Arbitration & IPFS Cryptographic Witness"
            anchor      = "aiagency101.pty"
            status      = "ACTIVE"
        }
        OasisApp = [ordered]@{
            layer       = "DeFi Vault, Liquidity & Uninterrupted User Data Telemetry"
            treasury    = "0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11"
            status      = "ACTIVE"
        }
    }
}
$RbdoeNetKernel | ConvertTo-Json -Depth 5
