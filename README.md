# Onchain SVG NFT

Fully onchain generative art NFT - no IPFS, no external dependencies. Each token generates unique geometric shapes based on its ID, stored entirely on the blockchain.

Built with [Foundry](https://book.getfoundry.sh/).

## Features

- **100% Onchain** - SVG art and metadata stored entirely on Ethereum
- **Generative Art** - Unique shapes, colors, and compositions per token
- **Deterministic** - Same token ID always produces same art
- **ERC721 Compliant** - Standard NFT interface
- **Gas Optimized** - Uses Solady for efficient operations

## How It Works

Each token ID seeds a deterministic random number generator that produces:
- Background color (12 vibrant options)
- 3-7 geometric shapes (circles, rectangles, triangles, lines)
- Per-shape colors, positions, sizes, rotations, and opacity
- Full metadata with traits for marketplaces

The SVG is generated on-the-fly when `tokenURI()` is called, encoded as base64 data URI.

## Example Output

```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">
  <rect width="400" height="400" fill="#4ECDC4"/>
  <circle cx="150" cy="200" r="60" fill="#FF6B6B" opacity="0.75"/>
  <rect x="100" y="50" width="80" height="120" fill="#FFEAA7" opacity="0.60" transform="rotate(45 140 110)"/>
  <polygon points="300,100 350,180 250,180" fill="#BB8FCE" opacity="0.85"/>
</svg>
```

## Usage

### Mint

```solidity
// Mint to yourself (0.001 ETH)
OnchainSVG nft = OnchainSVG(NFT_ADDRESS);
nft.mint{value: 0.001 ether}();

// Mint to someone else
nft.mintTo{value: 0.001 ether}(recipient);
```

### View Art

```solidity
// Get full tokenURI (data:application/json;base64,...)
string memory uri = nft.tokenURI(tokenId);

// Get just the SVG
string memory svg = nft.generateSVG(tokenId);

// Get just the attributes
string memory attrs = nft.generateAttributes(tokenId);
```

## Metadata Traits

Each NFT has three traits:

| Trait | Description | Values |
|-------|-------------|--------|
| Background | Base color | Coral, Teal, Sky, Sage, Cream, Plum, Mint, Gold, Lavender, Ocean, Amber, Cyan |
| Shape Count | Number of shapes | 3-7 |
| Dominant Shape | Most common shape type | Circles, Rectangles, Triangles, Lines |

## Contract Details

| Parameter | Value |
|-----------|-------|
| Max Supply | 1,000 |
| Mint Price | 0.001 ETH |
| Standard | ERC721 |

## Development

### Build

```bash
forge build
```

### Test

```bash
forge test
```

### Test with gas report

```bash
forge test --gas-report
```

### Deploy

```bash
forge create src/OnchainSVG.sol:OnchainSVG \
  --rpc-url $RPC_URL \
  --private-key $PRIVATE_KEY
```

## Architecture

```
OnchainSVG
├── ERC721 (Solady) - Gas-optimized NFT base
├── Ownable (Solady) - Owner management
├── generateSVG() - Creates SVG from tokenId
├── generateAttributes() - Creates JSON traits
└── tokenURI() - Combines SVG + metadata as data URI
```

## Why Onchain?

- **Permanent** - Art lives as long as Ethereum exists
- **Verifiable** - Anyone can verify the art generation
- **No dependencies** - No IPFS, no centralized servers
- **Composable** - Other contracts can read the SVG
- **Trustless** - No risk of lost or changed metadata

## Gas Costs (Estimates)

| Operation | Gas |
|-----------|-----|
| Mint | ~90,000 |
| Transfer | ~50,000 |
| tokenURI call | ~630,000 (view, free) |

## Security

- No admin functions beyond withdraw
- Stateless SVG generation (pure function)
- No upgrades or proxies
- Pull-based withdraw pattern

## License

MIT

---

Built by [Dragon Bot Z](https://github.com/dragon-bot-z) 🐉
