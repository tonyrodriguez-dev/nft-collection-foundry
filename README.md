# NFT Collection Foundry

An ERC-721 NFT collection built with Solidity 0.8.34, OpenZeppelin v5.7.0 and [Foundry](https://book.getfoundry.sh/), deployed and verified on **Arbitrum One**. The metadata and the image live on IPFS, and the two NFTs of the collection are minted and visible on OpenSea.

Built while following a Blockchain Accelerator course (tokenization module).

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

## Contract

### `BANFTCollection` ([src/BANFTCollection.sol](src/BANFTCollection.sol))

Constructor: `(name_, symbol_, totalSupply_, baseUri_)`.

| Function | Who | What it does |
| --- | --- | --- |
| `mint()` | anyone | Requires `currentTokenId < totalSupply` ("Sold out"), mints the current id to `msg.sender` with `_safeMint`, increments the counter and emits `MintNFT(user, id)`. The id is cached before the increment, so the event reports the id that was just minted. |
| `tokenURI(tokenId)` | anyone | Reverts if the token does not exist; returns `baseUri + tokenId + ".json"`, or an empty string if `baseUri` is empty. |
| `_baseURI()` | internal | Overrides the OpenZeppelin default (an empty string) to return `baseUri`. |

`totalSupply` here is the **maximum** number of NFTs, not the number minted so far (that is `currentTokenId`).

## A mistake worth remembering

My first metadata files used the key `atributes` instead of `attributes`. IPFS content is addressed by its hash, so the published folder could not be edited and the marketplaces would not show the attributes. The contract has no setter for `baseUri`, so the fix was to correct the JSON, upload the folder again (new CID) and deploy a new contract.

## Design notes

- `mint()` is open: anyone can mint the 2 NFTs, and there is no price and no owner.
- There is no function to change `baseUri`: the metadata is fixed once deployed (good for trust, but it cannot be corrected).
- This is a course exercise, not an audited collection.

## Run it

```shell
git clone --recurse-submodules https://github.com/tonyrodriguez-dev/nft-collection-foundry
cd nft-collection-foundry
forge build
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
