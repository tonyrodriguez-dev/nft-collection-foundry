// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import {Test} from "forge-std/Test.sol";
import {BANFTCollection} from "../src/BANFTCollection.sol";

contract NoReceiver {}

contract GoodReceiver {
    function onERC721Received(address, address, uint256, bytes calldata) external pure returns (bytes4) {
        return this.onERC721Received.selector;
    }
}

contract BANFTCollectionTest is Test {
    string constant NAME = "Blockchain Accelerator NFT";
    string constant SYMBOL = "BANFT";
    uint256 constant SUPPLY = 2;
    string constant BASE_URI = "ipfs://CID_OF_THE_FOLDER/";

    BANFTCollection nft;
    address ana = makeAddr("ana");
    address luis = makeAddr("luis");

    event MintNFT(address userAddress_, uint256 tokenId);

    function setUp() public {
        nft = new BANFTCollection(NAME, SYMBOL, SUPPLY, BASE_URI);
    }

    // ---------- deployment ----------

    function testConstructorStoresValues() public view {
        assertEq(nft.name(), NAME);
        assertEq(nft.symbol(), SYMBOL);
        assertEq(nft.totalSupply(), SUPPLY);
        assertEq(nft.baseUri(), BASE_URI);
        assertEq(nft.currentTokenId(), 0);
    }

    // ---------- mint ----------

    function testFirstMintGivesTokenZeroToCaller() public {
        vm.prank(ana);
        nft.mint();

        assertEq(nft.ownerOf(0), ana);
        assertEq(nft.balanceOf(ana), 1);
        assertEq(nft.currentTokenId(), 1);
    }

    function testIdsAreAssignedInOrderToDifferentUsers() public {
        vm.prank(ana);
        nft.mint();
        vm.prank(luis);
        nft.mint();

        assertEq(nft.ownerOf(0), ana);
        assertEq(nft.ownerOf(1), luis);
        assertEq(nft.currentTokenId(), 2);
    }

    function testMintEmitsEventWithTheMintedId() public {
        vm.expectEmit();
        emit MintNFT(ana, 0);
        vm.prank(ana);
        nft.mint();

        vm.expectEmit();
        emit MintNFT(luis, 1);
        vm.prank(luis);
        nft.mint();
    }

    function testThirdMintRevertsSoldOut() public {
        vm.startPrank(ana);
        nft.mint();
        nft.mint();

        vm.expectRevert("Sold out");
        nft.mint();
        vm.stopPrank();

        assertEq(nft.currentTokenId(), SUPPLY);
    }

    function testMintToContractThatCanNotReceiveReverts() public {
        NoReceiver noReceiver = new NoReceiver();

        vm.prank(address(noReceiver));
        vm.expectRevert(abi.encodeWithSignature("ERC721InvalidReceiver(address)", address(noReceiver)));
        nft.mint();
    }

    function testMintToContractThatCanReceiveWorks() public {
        GoodReceiver receiver = new GoodReceiver();

        vm.prank(address(receiver));
        nft.mint();

        assertEq(nft.ownerOf(0), address(receiver));
    }

    function testFuzzMintGoesToTheCaller(address user) public {
        vm.assume(user != address(0));
        vm.assume(user.code.length == 0);

        vm.prank(user);
        nft.mint();

        assertEq(nft.ownerOf(0), user);
    }

    // ---------- tokenURI ----------

    function testTokenURIEndsWithJsonExtension() public {
        vm.startPrank(ana);
        nft.mint();
        nft.mint();
        vm.stopPrank();

        assertEq(nft.tokenURI(0), "ipfs://CID_OF_THE_FOLDER/0.json");
        assertEq(nft.tokenURI(1), "ipfs://CID_OF_THE_FOLDER/1.json");
    }

    function testTokenURIOfNotMintedTokenReverts() public {
        vm.expectRevert(abi.encodeWithSignature("ERC721NonexistentToken(uint256)", 0));
        nft.tokenURI(0);
    }

    function testTokenURIIsEmptyWithoutBaseUri() public {
        BANFTCollection noBase = new BANFTCollection(NAME, SYMBOL, SUPPLY, "");
        vm.prank(ana);
        noBase.mint();

        assertEq(noBase.tokenURI(0), "");
    }

    // ---------- metadata files ----------

    function testMetadataFilesHaveTheStandardKeys() public view {
        string[2] memory files = ["uris/0.json", "uris/1.json"];
        for (uint256 i = 0; i < files.length; i++) {
            string memory json = vm.readFile(files[i]);
            assertTrue(vm.keyExistsJson(json, ".name"), "name");
            assertTrue(vm.keyExistsJson(json, ".description"), "description");
            assertTrue(vm.keyExistsJson(json, ".image"), "image");
            assertTrue(vm.keyExistsJson(json, ".attributes"), "attributes");
        }
    }
}
