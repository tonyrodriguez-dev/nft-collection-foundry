# NFT Collection Foundry

An ERC-721 NFT collection built with Solidity 0.8.34, OpenZeppelin v5.7.0 and [Foundry](https://book.getfoundry.sh/), deployed and verified on **Arbitrum One**. The metadata and the image live on IPFS, and the two NFTs of the collection are minted and visible on OpenSea.

Built while following a Blockchain Accelerator course (tokenization module). The contract matches the course material; the 12 tests, the review and the documentation are my own work.

## Live deployment

| | |
| --- | --- |
| Network | Arbitrum One (chain id 42161) |
| Contract | [`0xce36128cc5906c9585645947fd82bff90549754f`](https://arbiscan.io/address/0xce36128cc5906c9585645947fd82bff90549754f#code) (verified source) |
| Metadata folder (IPFS) | `ipfs://bafybeiczz75cnlaa5h4xjqcwgknbeknfen6d5laxezbesrrw6a3vwcjhmy/` (same files as [`uris/`](uris)) |
| Supply | 2 NFTs (token ids 0 and 1), both minted |
| OpenSea | [NFT #0](https://opensea.io/item/arbitrum/0xce36128cc5906c9585645947fd82bff90549754f/0) |

`src/BANFTCollection.sol` is kept exactly as it was deployed and verified (including its `UNLICENSED` header); the rest of the repository is MIT.

## How it works

```
mint() -> _safeMint(msg.sender, currentTokenId) -> tokenURI(id) = baseUri + id + ".json"
       -> JSON on IPFS (name, description, image, attributes) -> image on IPFS
```

An NFT does not contain its image. The contract stores who owns each `tokenId`; `tokenURI(tokenId)` returns the address of a JSON file with the metadata, and that JSON has a link to the image. Marketplaces such as OpenSea read that chain to show the NFT.

## Concepts practiced

- ERC-721 with OpenZeppelin: inheriting `ERC721` and calling its constructor with a name and a symbol
- `internal` vs `external`: `_safeMint` is internal, so a public `mint()` is needed for users
- A sequential `tokenId` counter with a supply limit (`require(currentTokenId < totalSupply)`)
- Overriding `_baseURI()` and `tokenURI()` (adding the `.json` extension) and the `Strings` library with `using Strings for uint256`
- Metadata JSON standard and IPFS (CIDs, Pinata): images first, then the folder
- A Foundry deployment script: `Script`, `run()`, `vm.envUint`, `vm.startBroadcast` / `vm.stopBroadcast`
- Deploying with `forge script --broadcast --verify`, keeping the private key in `.env`, and verifying the source on Arbiscan
- Foundry tests: `vm.prank`, `vm.expectRevert`, `vm.expectEmit`, fuzzing, `vm.readFile` and `vm.keyExistsJson`

## Contract

### `BANFTCollection` ([src/BANFTCollection.sol](src/BANFTCollection.sol))

Constructor: `(name_, symbol_, totalSupply_, baseUri_)`.

| Function | Who | What it does |
| --- | --- | --- |
| `mint()` | anyone | Requires `currentTokenId < totalSupply` ("Sold out"), mints the current id to `msg.sender` with `_safeMint`, increments the counter and emits `MintNFT(user, id)`. The id is cached before the increment, so the event reports the id that was just minted. |
| `tokenURI(tokenId)` | anyone | Reverts if the token does not exist; returns `baseUri + tokenId + ".json"`, or an empty string if `baseUri` is empty. |
| `_baseURI()` | internal | Overrides the OpenZeppelin default (an empty string) to return `baseUri`. |

`totalSupply` here is the **maximum** number of NFTs, not the number minted so far (that is `currentTokenId`).

## Tests

Run `forge test`: **12 pass, 0 fail**, and `BANFTCollection` has 100% line, statement, branch and function coverage.

| Test | What it checks |
| --- | --- |
| `testConstructorStoresValues` | name, symbol, supply, base URI and counter after deployment |
| `testFirstMintGivesTokenZeroToCaller` | the first mint is token 0 and belongs to the caller |
| `testIdsAreAssignedInOrderToDifferentUsers` | ids 0 and 1 go to different users, counter ends at 2 |
| `testMintEmitsEventWithTheMintedId` | `MintNFT` reports the id that was minted, not the next one |
| `testThirdMintRevertsSoldOut` | the third mint reverts with "Sold out" |
| `testMintToContractThatCanNotReceiveReverts` | `_safeMint` rejects a contract that cannot receive NFTs |
| `testMintToContractThatCanReceiveWorks` | a contract implementing `onERC721Received` can receive one |
| `testFuzzMintGoesToTheCaller` | for any normal address, the caller owns token 0 |
| `testTokenURIEndsWithJsonExtension` | `tokenURI(0)` and `tokenURI(1)` end in `0.json` / `1.json` |
| `testTokenURIOfNotMintedTokenReverts` | `tokenURI` of a token that does not exist reverts |
| `testTokenURIIsEmptyWithoutBaseUri` | an empty base URI gives an empty `tokenURI` |
| `testMetadataFilesHaveTheStandardKeys` | `uris/0.json` and `uris/1.json` contain `name`, `description`, `image` and `attributes` |

I also broke the contract on purpose (four mutations: an event using `currentTokenId--`, `<=` instead of `<`, a missing `.json`, and the wrong key `atributes`) and each one makes at least one test fail.

## A mistake worth remembering

My first metadata files used the key `atributes` instead of `attributes`. IPFS content is addressed by its hash, so the published folder could not be edited and the marketplaces would not show the attributes. The contract has no setter for `baseUri`, so the fix was to correct the JSON, upload the folder again (new CID) and deploy a new contract. `testMetadataFilesHaveTheStandardKeys` now guards against it.

## Design notes

- `mint()` is open: anyone can mint the 2 NFTs, and there is no price and no owner.
- There is no function to change `baseUri`: the metadata is fixed once deployed (good for trust, but it cannot be corrected).
- This is a course exercise, not an audited collection.

## Run it

```shell
git clone --recurse-submodules https://github.com/tonyrodriguez-dev/nft-collection-foundry
cd nft-collection-foundry
forge build
forge test
forge coverage
```

## Deploy

Create a `.env` file (it is git-ignored, never commit it):

```shell
PRIVATE_KEY=0x...
ETHERSCAN_API_KEY=...
```

Edit `baseUri_` in [script/DeployNFTCollection.s.sol](script/DeployNFTCollection.s.sol) (it must start with `ipfs://` and end with `/`), then:

```shell
forge script script/DeployNFTCollection.s.sol --rpc-url <ARBITRUM_RPC_URL> --broadcast --verify
```

Without `--broadcast` the script only simulates. The wallet needs ETH on Arbitrum to pay the gas.
