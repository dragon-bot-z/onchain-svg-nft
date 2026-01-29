// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test, console2} from "forge-std/Test.sol";
import {OnchainSVG} from "../src/OnchainSVG.sol";

contract OnchainSVGTest is Test {
    OnchainSVG public nft;

    address public owner = address(this);
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    function setUp() public {
        nft = new OnchainSVG();
        vm.deal(alice, 10 ether);
        vm.deal(bob, 10 ether);
    }

    // Allow test contract to receive ETH
    receive() external payable {}

    /*//////////////////////////////////////////////////////////////
                              METADATA
    //////////////////////////////////////////////////////////////*/

    function test_name() public view {
        assertEq(nft.name(), "Onchain Shapes");
    }

    function test_symbol() public view {
        assertEq(nft.symbol(), "SHAPES");
    }

    /*//////////////////////////////////////////////////////////////
                              MINTING
    //////////////////////////////////////////////////////////////*/

    function test_mint() public {
        vm.prank(alice);
        uint256 tokenId = nft.mint{value: 0.001 ether}();

        assertEq(tokenId, 0);
        assertEq(nft.ownerOf(0), alice);
        assertEq(nft.totalSupply(), 1);
    }

    function test_mint_multipleTokens() public {
        vm.prank(alice);
        uint256 id1 = nft.mint{value: 0.001 ether}();

        vm.prank(bob);
        uint256 id2 = nft.mint{value: 0.001 ether}();

        assertEq(id1, 0);
        assertEq(id2, 1);
        assertEq(nft.ownerOf(0), alice);
        assertEq(nft.ownerOf(1), bob);
        assertEq(nft.totalSupply(), 2);
    }

    function test_mint_acceptsExcessPayment() public {
        vm.prank(alice);
        nft.mint{value: 1 ether}();

        // Contract keeps all ETH sent (no refund mechanism)
        assertEq(address(nft).balance, 1 ether);
    }

    function test_mint_revertInsufficientPayment() public {
        vm.prank(alice);
        vm.expectRevert(OnchainSVG.InsufficientPayment.selector);
        nft.mint{value: 0.0009 ether}();
    }

    function test_mintTo() public {
        vm.prank(alice);
        uint256 tokenId = nft.mintTo{value: 0.001 ether}(bob);

        assertEq(tokenId, 0);
        assertEq(nft.ownerOf(0), bob);
    }

    function test_ownerMint() public {
        uint256 tokenId = nft.ownerMint(alice);

        assertEq(tokenId, 0);
        assertEq(nft.ownerOf(0), alice);
        assertEq(address(nft).balance, 0); // Free mint
    }

    function test_ownerMint_revertNotOwner() public {
        vm.prank(alice);
        vm.expectRevert();
        nft.ownerMint(alice);
    }

    function test_mint_revertMaxSupply() public {
        // Mint all 1000
        for (uint256 i = 0; i < 1000; i++) {
            nft.ownerMint(alice);
        }

        assertEq(nft.totalSupply(), 1000);

        // Try to mint one more
        vm.prank(alice);
        vm.expectRevert(OnchainSVG.MaxSupplyReached.selector);
        nft.mint{value: 0.001 ether}();
    }

    /*//////////////////////////////////////////////////////////////
                              TOKEN URI
    //////////////////////////////////////////////////////////////*/

    function test_tokenURI() public {
        nft.ownerMint(alice);

        string memory uri = nft.tokenURI(0);

        // Should start with data:application/json;base64,
        assertTrue(bytes(uri).length > 0);
        assertTrue(_startsWith(uri, "data:application/json;base64,"));
    }

    function test_tokenURI_revertNonexistent() public {
        vm.expectRevert();
        nft.tokenURI(0);
    }

    function test_tokenURI_differentPerToken() public {
        nft.ownerMint(alice);
        nft.ownerMint(alice);

        string memory uri0 = nft.tokenURI(0);
        string memory uri1 = nft.tokenURI(1);

        // URIs should be different
        assertTrue(keccak256(bytes(uri0)) != keccak256(bytes(uri1)));
    }

    /*//////////////////////////////////////////////////////////////
                              SVG GENERATION
    //////////////////////////////////////////////////////////////*/

    function test_generateSVG() public view {
        string memory svg = nft.generateSVG(0);

        // Should be valid SVG
        assertTrue(bytes(svg).length > 0);
        assertTrue(_startsWith(svg, "<svg"));
        assertTrue(_contains(svg, "</svg>"));
    }

    function test_generateSVG_deterministic() public view {
        string memory svg1 = nft.generateSVG(42);
        string memory svg2 = nft.generateSVG(42);

        // Same tokenId should produce same SVG
        assertEq(keccak256(bytes(svg1)), keccak256(bytes(svg2)));
    }

    function test_generateSVG_uniquePerToken() public view {
        string memory svg0 = nft.generateSVG(0);
        string memory svg1 = nft.generateSVG(1);
        string memory svg100 = nft.generateSVG(100);

        // Different tokenIds should produce different SVGs
        assertTrue(keccak256(bytes(svg0)) != keccak256(bytes(svg1)));
        assertTrue(keccak256(bytes(svg1)) != keccak256(bytes(svg100)));
    }

    function test_generateSVG_containsShapes() public view {
        string memory svg = nft.generateSVG(0);

        // Should contain background rect
        assertTrue(_contains(svg, "<rect"));

        // Should contain at least one shape element
        bool hasCircle = _contains(svg, "<circle");
        bool hasRect = _contains(svg, "rect");
        bool hasPolygon = _contains(svg, "<polygon");
        bool hasLine = _contains(svg, "<line");

        assertTrue(hasCircle || hasRect || hasPolygon || hasLine);
    }

    /*//////////////////////////////////////////////////////////////
                              ATTRIBUTES
    //////////////////////////////////////////////////////////////*/

    function test_generateAttributes() public view {
        string memory attrs = nft.generateAttributes(0);

        // Should be valid JSON array
        assertTrue(_startsWith(attrs, "["));
        assertTrue(_contains(attrs, "]"));
        assertTrue(_contains(attrs, "Background"));
        assertTrue(_contains(attrs, "Shape Count"));
        assertTrue(_contains(attrs, "Dominant Shape"));
    }

    function test_generateAttributes_deterministic() public view {
        string memory attrs1 = nft.generateAttributes(42);
        string memory attrs2 = nft.generateAttributes(42);

        assertEq(keccak256(bytes(attrs1)), keccak256(bytes(attrs2)));
    }

    /*//////////////////////////////////////////////////////////////
                              WITHDRAW
    //////////////////////////////////////////////////////////////*/

    function test_withdraw() public {
        // Mint some tokens to accumulate ETH
        vm.prank(alice);
        nft.mint{value: 0.001 ether}();
        vm.prank(bob);
        nft.mint{value: 0.001 ether}();

        assertEq(address(nft).balance, 0.002 ether);

        uint256 ownerBalanceBefore = owner.balance;

        nft.withdraw();

        assertEq(address(nft).balance, 0);
        assertEq(owner.balance, ownerBalanceBefore + 0.002 ether);
    }

    function test_withdraw_revertNotOwner() public {
        vm.prank(alice);
        nft.mint{value: 0.001 ether}();

        vm.prank(alice);
        vm.expectRevert();
        nft.withdraw();
    }

    /*//////////////////////////////////////////////////////////////
                              CONSTANTS
    //////////////////////////////////////////////////////////////*/

    function test_constants() public view {
        assertEq(nft.MAX_SUPPLY(), 1000);
        assertEq(nft.MINT_PRICE(), 0.001 ether);
    }

    /*//////////////////////////////////////////////////////////////
                              FUZZ TESTS
    //////////////////////////////////////////////////////////////*/

    function testFuzz_generateSVG_noRevert(uint256 tokenId) public view {
        // Should never revert
        nft.generateSVG(tokenId);
    }

    function testFuzz_generateAttributes_noRevert(uint256 tokenId) public view {
        // Should never revert
        nft.generateAttributes(tokenId);
    }

    function testFuzz_mint_withExactPayment(uint8 count) public {
        vm.assume(count > 0 && count <= 100);

        for (uint256 i = 0; i < count; i++) {
            vm.prank(alice);
            nft.mint{value: 0.001 ether}();
        }

        assertEq(nft.totalSupply(), count);
    }

    /*//////////////////////////////////////////////////////////////
                              HELPERS
    //////////////////////////////////////////////////////////////*/

    function _startsWith(string memory str, string memory prefix) internal pure returns (bool) {
        bytes memory strBytes = bytes(str);
        bytes memory prefixBytes = bytes(prefix);

        if (strBytes.length < prefixBytes.length) return false;

        for (uint256 i = 0; i < prefixBytes.length; i++) {
            if (strBytes[i] != prefixBytes[i]) return false;
        }
        return true;
    }

    function _contains(string memory str, string memory substr) internal pure returns (bool) {
        bytes memory strBytes = bytes(str);
        bytes memory substrBytes = bytes(substr);

        if (strBytes.length < substrBytes.length) return false;

        for (uint256 i = 0; i <= strBytes.length - substrBytes.length; i++) {
            bool found = true;
            for (uint256 j = 0; j < substrBytes.length; j++) {
                if (strBytes[i + j] != substrBytes[j]) {
                    found = false;
                    break;
                }
            }
            if (found) return true;
        }
        return false;
    }
}
