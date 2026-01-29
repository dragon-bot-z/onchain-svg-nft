// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "solady/tokens/ERC721.sol";
import {Ownable} from "solady/auth/Ownable.sol";
import {LibString} from "solady/utils/LibString.sol";
import {Base64} from "solady/utils/Base64.sol";

/// @title OnchainSVG
/// @notice Fully onchain generative SVG NFT - no IPFS, no external dependencies
/// @author Dragon Bot Z 🐉
contract OnchainSVG is ERC721, Ownable {
    using LibString for uint256;
    using LibString for address;

    /*//////////////////////////////////////////////////////////////
                                ERRORS
    //////////////////////////////////////////////////////////////*/

    error MaxSupplyReached();
    error InsufficientPayment();
    error WithdrawFailed();

    /*//////////////////////////////////////////////////////////////
                                STORAGE
    //////////////////////////////////////////////////////////////*/

    uint256 public constant MAX_SUPPLY = 1000;
    uint256 public constant MINT_PRICE = 0.001 ether;
    
    uint256 private _tokenIdCounter;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    constructor() {
        _initializeOwner(msg.sender);
    }

    /*//////////////////////////////////////////////////////////////
                            ERC721 METADATA
    //////////////////////////////////////////////////////////////*/

    function name() public pure override returns (string memory) {
        return "Onchain Shapes";
    }

    function symbol() public pure override returns (string memory) {
        return "SHAPES";
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        if (!_exists(tokenId)) revert TokenDoesNotExist();

        string memory svg = generateSVG(tokenId);
        string memory attributes = generateAttributes(tokenId);

        string memory json = string(
            abi.encodePacked(
                '{"name":"Shape #',
                tokenId.toString(),
                '","description":"Fully onchain generative art. Each token produces unique geometric shapes based on its ID.","image":"data:image/svg+xml;base64,',
                Base64.encode(bytes(svg)),
                '","attributes":',
                attributes,
                "}"
            )
        );

        return string(abi.encodePacked("data:application/json;base64,", Base64.encode(bytes(json))));
    }

    /*//////////////////////////////////////////////////////////////
                              MINTING
    //////////////////////////////////////////////////////////////*/

    function mint() external payable returns (uint256) {
        if (_tokenIdCounter >= MAX_SUPPLY) revert MaxSupplyReached();
        if (msg.value < MINT_PRICE) revert InsufficientPayment();

        uint256 tokenId = _tokenIdCounter++;
        _mint(msg.sender, tokenId);
        return tokenId;
    }

    function mintTo(address to) external payable returns (uint256) {
        if (_tokenIdCounter >= MAX_SUPPLY) revert MaxSupplyReached();
        if (msg.value < MINT_PRICE) revert InsufficientPayment();

        uint256 tokenId = _tokenIdCounter++;
        _mint(to, tokenId);
        return tokenId;
    }

    /// @notice Owner can mint for free (for testing/giveaways)
    function ownerMint(address to) external onlyOwner returns (uint256) {
        if (_tokenIdCounter >= MAX_SUPPLY) revert MaxSupplyReached();
        
        uint256 tokenId = _tokenIdCounter++;
        _mint(to, tokenId);
        return tokenId;
    }

    /*//////////////////////////////////////////////////////////////
                              SVG GENERATION
    //////////////////////////////////////////////////////////////*/

    function generateSVG(uint256 tokenId) public pure returns (string memory) {
        // Derive deterministic randomness from tokenId
        uint256 seed = uint256(keccak256(abi.encodePacked(tokenId)));

        // Background color
        string memory bgColor = _getColor(seed);
        seed = _nextRandom(seed);

        // Number of shapes (3-7)
        uint256 shapeCount = 3 + (seed % 5);
        seed = _nextRandom(seed);

        // Build shapes
        string memory shapes = "";
        for (uint256 i = 0; i < shapeCount; i++) {
            shapes = string(abi.encodePacked(shapes, _generateShape(seed, i)));
            seed = _nextRandom(seed);
        }

        return string(
            abi.encodePacked(
                '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 400 400">',
                '<rect width="400" height="400" fill="',
                bgColor,
                '"/>',
                shapes,
                "</svg>"
            )
        );
    }

    function _generateShape(uint256 seed, uint256 index) internal pure returns (string memory) {
        uint256 shapeType = seed % 4;
        seed = _nextRandom(seed);

        string memory color = _getColor(seed);
        seed = _nextRandom(seed);

        uint256 opacity = 40 + (seed % 60); // 40-99%
        seed = _nextRandom(seed);

        if (shapeType == 0) {
            return _generateCircle(seed, color, opacity);
        } else if (shapeType == 1) {
            return _generateRect(seed, color, opacity);
        } else if (shapeType == 2) {
            return _generateTriangle(seed, color, opacity);
        } else {
            return _generateLine(seed, color, opacity, index);
        }
    }

    function _generateCircle(
        uint256 seed,
        string memory color,
        uint256 opacity
    ) internal pure returns (string memory) {
        uint256 cx = 50 + (seed % 300);
        seed = _nextRandom(seed);
        uint256 cy = 50 + (seed % 300);
        seed = _nextRandom(seed);
        uint256 r = 20 + (seed % 80);

        return string(
            abi.encodePacked(
                '<circle cx="',
                cx.toString(),
                '" cy="',
                cy.toString(),
                '" r="',
                r.toString(),
                '" fill="',
                color,
                '" opacity="0.',
                opacity.toString(),
                '"/>'
            )
        );
    }

    function _generateRect(
        uint256 seed,
        string memory color,
        uint256 opacity
    ) internal pure returns (string memory) {
        uint256 x = seed % 300;
        seed = _nextRandom(seed);
        uint256 y = seed % 300;
        seed = _nextRandom(seed);
        uint256 w = 30 + (seed % 100);
        seed = _nextRandom(seed);
        uint256 h = 30 + (seed % 100);
        seed = _nextRandom(seed);
        uint256 rotation = seed % 360;

        return string(
            abi.encodePacked(
                '<rect x="',
                x.toString(),
                '" y="',
                y.toString(),
                '" width="',
                w.toString(),
                '" height="',
                h.toString(),
                '" fill="',
                color,
                '" opacity="0.',
                opacity.toString(),
                '" transform="rotate(',
                rotation.toString(),
                " ",
                (x + w / 2).toString(),
                " ",
                (y + h / 2).toString(),
                ')"/>'
            )
        );
    }

    function _generateTriangle(
        uint256 seed,
        string memory color,
        uint256 opacity
    ) internal pure returns (string memory) {
        // Ensure x1 is large enough for subtraction
        uint256 x1 = 100 + (seed % 200);
        seed = _nextRandom(seed);
        uint256 y1 = 50 + (seed % 300);
        seed = _nextRandom(seed);
        uint256 size = 40 + (seed % 60);

        // Generate triangle points (top vertex, bottom-right, bottom-left)
        // x1 is guaranteed >= 100, size max is 100, so x1 - size/2 is always >= 50
        string memory points = string(
            abi.encodePacked(
                x1.toString(),
                ",",
                y1.toString(),
                " ",
                (x1 + size).toString(),
                ",",
                (y1 + size).toString(),
                " ",
                (x1 - size / 2).toString(),
                ",",
                (y1 + size).toString()
            )
        );

        return string(
            abi.encodePacked(
                '<polygon points="',
                points,
                '" fill="',
                color,
                '" opacity="0.',
                opacity.toString(),
                '"/>'
            )
        );
    }

    function _generateLine(
        uint256 seed,
        string memory color,
        uint256 opacity,
        uint256 /* index */
    ) internal pure returns (string memory) {
        uint256 x1 = seed % 400;
        seed = _nextRandom(seed);
        uint256 y1 = seed % 400;
        seed = _nextRandom(seed);
        uint256 x2 = seed % 400;
        seed = _nextRandom(seed);
        uint256 y2 = seed % 400;
        seed = _nextRandom(seed);
        uint256 strokeWidth = 2 + (seed % 8);

        return string(
            abi.encodePacked(
                '<line x1="',
                x1.toString(),
                '" y1="',
                y1.toString(),
                '" x2="',
                x2.toString(),
                '" y2="',
                y2.toString(),
                '" stroke="',
                color,
                '" stroke-width="',
                strokeWidth.toString(),
                '" opacity="0.',
                opacity.toString(),
                '"/>'
            )
        );
    }

    /*//////////////////////////////////////////////////////////////
                              COLOR UTILS
    //////////////////////////////////////////////////////////////*/

    function _getColor(uint256 seed) internal pure returns (string memory) {
        // 12 vibrant colors
        string[12] memory colors = [
            "#FF6B6B", // coral red
            "#4ECDC4", // teal
            "#45B7D1", // sky blue
            "#96CEB4", // sage
            "#FFEAA7", // cream yellow
            "#DDA0DD", // plum
            "#98D8C8", // mint
            "#F7DC6F", // gold
            "#BB8FCE", // lavender
            "#85C1E9", // light blue
            "#F8B500", // amber
            "#00CED1"  // dark cyan
        ];
        return colors[seed % 12];
    }

    function _nextRandom(uint256 seed) internal pure returns (uint256) {
        return uint256(keccak256(abi.encodePacked(seed)));
    }

    /*//////////////////////////////////////////////////////////////
                            ATTRIBUTES
    //////////////////////////////////////////////////////////////*/

    function generateAttributes(uint256 tokenId) public pure returns (string memory) {
        uint256 seed = uint256(keccak256(abi.encodePacked(tokenId)));
        
        // Background trait
        uint256 bgIndex = seed % 12;
        seed = _nextRandom(seed);
        
        // Shape count
        uint256 shapeCount = 3 + (seed % 5);
        seed = _nextRandom(seed);
        
        // Dominant shape (most common in this token)
        uint256 dominantShape = seed % 4;
        
        string[12] memory bgNames = [
            "Coral", "Teal", "Sky", "Sage", "Cream", "Plum",
            "Mint", "Gold", "Lavender", "Ocean", "Amber", "Cyan"
        ];
        
        string[4] memory shapeNames = ["Circles", "Rectangles", "Triangles", "Lines"];
        
        return string(
            abi.encodePacked(
                '[{"trait_type":"Background","value":"',
                bgNames[bgIndex],
                '"},{"trait_type":"Shape Count","value":"',
                shapeCount.toString(),
                '"},{"trait_type":"Dominant Shape","value":"',
                shapeNames[dominantShape],
                '"}]'
            )
        );
    }

    /*//////////////////////////////////////////////////////////////
                              ADMIN
    //////////////////////////////////////////////////////////////*/

    function withdraw() external onlyOwner {
        (bool success,) = msg.sender.call{value: address(this).balance}("");
        if (!success) revert WithdrawFailed();
    }

    /*//////////////////////////////////////////////////////////////
                              VIEW UTILS
    //////////////////////////////////////////////////////////////*/

    function totalSupply() external view returns (uint256) {
        return _tokenIdCounter;
    }

    function _exists(uint256 tokenId) internal view override returns (bool) {
        return tokenId < _tokenIdCounter;
    }
}
