# BioMerkleOracle — Sovereign Cryptographic Witness & 1-of-1 ERC-721 Registry

**Author & Rights Holder:** Robert Doe (`aiagency101.xyo` | `aiagency101.pty` | `robdoe.com` | NSW, Australia)  
**ED25519 Signer Fingerprint:** `SHA256:FU2Ye8i+3XsfUVCiOG9owcFBh2Jh871xJ9A+cVWynvI`  
**Jurisdiction:** New South Wales, Commonwealth of Australia (*Copyright Act 1968* Cth)

---

## 1. Verified Public Mainnet Holdings (`REAL_WORLD_VERIFIED_ASSETS_ONLY.json`)

| Network | Public Address | Verified On-Chain Balance | Verification Source |
| :--- | :--- | :--- | :--- |
| **Ethereum Mainnet** | `0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11` | `0.026195 ETH` | Live Ethereum Mainnet RPC |
| **BNB Smart Chain** | `0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11` | `0.056765 BNB` | Live BSC Mainnet RPC |
| **Arbitrum One** | `0x912Ca5fa7E73146E62A48A372f9Fe9517E4b6a11` | `0.000272 ETH` | Live Arbitrum Mainnet RPC |
| **Polygon PoS (`UNSRegistry`)** | `0x1AE2AF702063d304F8EBAC2153c91D79c62E381c` | `21 Minted Domain NFTs` | Polygon `0xa9a6A362...` |

---

## 2. Zero-Gas 1-of-1 ERC-721 Domain Registry (25 Domains)

* **Primary Self-Custody Vault:** `0x84CA4aFC3F395ebc0b519680B546Cd604C9c2018` (`aiagency101.xyo`)
* **Gasless Auto-Mint Relay (`Custody Lite`):** `0x1AE2AF702063d304F8EBAC2153c91D79c62E381c`
* **Local Solidity 1-of-1 Registry Contract:** `0xB5A296FAc05Fa8B5e8707E5E525b8C51aa6137F1` (`SovereignDotComRegistry.sol`)
* **Tokenized `.com` & Web3 Portfolio (25 Domains):** `1.com`, `robdoe.com` (Listed `$200,000 USD`), `orchardappletree.com`, `romanticio.com`, `theonlyio.com`, `aiagency101.xyo`, `aiagency101.pw`, `robdoe.pw`, `robertdoe.pw`, `robertdoe.zil`, `bundlco.bio`, `fleecedoe.brave`, `fleecedoe.pw`, `robdoe.brave`, `soakdoe.her`, `soakdoe.pw`, `surchargedoe.her`, `surchargedoe.pw`, `orchardappletree.info`, `orchardappletree.link`, `romanticio.info`, `romanticio.link`, `theonlyio.info`, `theonlyio.link`, `web3io.pw`.

---

## 3. Multi-Account GitHub External Witness Topology

* **Primary Account (`LadbotOneLad`):** `BioMerkleOracle`, `RobDoe-Merkle-Core`, `robdoerootauthority`
* **Secondary Account (`backupsonbackupsrobby-cyber`):** `Witnessing_state_layer`, `bitcoin-erc721`
* **Tertiary Account (`LESSGOObitty`):** `RobDoe-Merkle-Core` (Trinity Release Mirror)

---

## 4. Offline Cryptographic Verification

Every `.json` and `.csv` seal in this repository is accompanied by a `.sha256` checksum and a detached ED25519 `.sig` signature verifiable via OpenSSH:

```powershell
ssh-keygen -Y verify -f allowed_signers -I "aiagency101.xyo" -n "aiagency101.pty" -s REAL_WORLD_VERIFIED_ASSETS_ONLY.json.sig < REAL_WORLD_VERIFIED_ASSETS_ONLY.json
```
