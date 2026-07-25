// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

interface AggregatorV3Interface {
    function latestRoundData()
        external
        view
        returns (
            uint80,
            int256,
            uint256,
            uint256,
            uint80
        );
}

contract ProphixySBT is ERC721, Ownable {
    using Strings for uint256;

    enum Role {
        TopForecaster,
        MarketCreator
    }

    uint256 private _nextTokenId = 1;

    string public baseTokenURI;

    mapping(address => bool) private _hasMinted;
    mapping(address => Role) private _roles;
    mapping(uint256 => Role) private _tokenRoles;

    address payable public treasury =
        payable(0x9F6A9F14D9016bD4FdCE9f98F0cFf20Cb9B056e2);

    AggregatorV3Interface public priceFeed;

    uint256 public constant TOP_FORECASTER_USD = 3e8;
    uint256 public constant MARKET_CREATOR_USD = 2e8;

    event Minted(
        address indexed user,
        uint256 indexed tokenId,
        Role role,
        uint256 amountPaid
    );

   constructor(
    string memory baseURI_
)
    ERC721("Prophixy Soulbound Token", "PSBT")
    Ownable(msg.sender)
{
    baseTokenURI = baseURI_;

        priceFeed = AggregatorV3Interface(
            0x694AA1769357215DE4FAC081bf1f309aDC325306
        );
    }
    function getLatestPrice() public view returns (uint256) {
        (, int256 price,,,) = priceFeed.latestRoundData();

        require(price > 0, "Invalid price");

        return uint256(price);
    }

    function usdToWei(uint256 usdAmount) public view returns (uint256) {
        uint256 ethPrice = getLatestPrice();

        // Chainlink returns ETH/USD with 8 decimals.
        // Result is returned in wei.
        return (usdAmount * 1 ether) / ethPrice;
    }

    function mint(Role role) external payable {
        require(!_hasMinted[msg.sender], "Already minted");

        uint256 requiredPayment;

        if (role == Role.TopForecaster) {
            requiredPayment = usdToWei(TOP_FORECASTER_USD);
        } else {
            requiredPayment = usdToWei(MARKET_CREATOR_USD);
        }

        require(msg.value >= requiredPayment, "Insufficient payment");

        uint256 tokenId = _nextTokenId++;

        _safeMint(msg.sender, tokenId);

        _hasMinted[msg.sender] = true;
        _roles[msg.sender] = role;
        _tokenRoles[tokenId] = role;

        (bool sent,) = treasury.call{value: requiredPayment}("");
        require(sent, "Treasury payment failed");

        // Refund any excess ETH sent
        if (msg.value > requiredPayment) {
            (bool refunded,) = payable(msg.sender).call{
                value: msg.value - requiredPayment
            }("");
            require(refunded, "Refund failed");
        }

        emit Minted(
            msg.sender,
            tokenId,
            role,
            requiredPayment
        );
    }    function hasMinted(address user) public view returns (bool) {
        return _hasMinted[user];
    }

    function getRole(address user) public view returns (Role) {
        require(_hasMinted[user], "User has not minted");
        return _roles[user];
    }

    function getRoleName(address user)
        public
        view
        returns (string memory)
    {
        require(_hasMinted[user], "User has not minted");

        if (_roles[user] == Role.TopForecaster) {
            return "Top Forecaster";
        }

        return "Market Creator";
    }

    function tokenRole(uint256 tokenId)
        public
        view
        returns (Role)
    {
        _requireOwned(tokenId);
        return _tokenRoles[tokenId];
    }

    function _baseURI()
        internal
        view
        override
        returns (string memory)
    {
        return baseTokenURI;
    }

    function tokenURI(
        uint256 tokenId
    )
        public
        view
        override
        returns (string memory)
    {
        _requireOwned(tokenId);

        return string(
            abi.encodePacked(
                baseTokenURI,
                "/",
                tokenId.toString(),
                ".json"
            )
        );
    }

    function setBaseURI(
        string memory newBaseURI
    )
        external
        onlyOwner
    {
        baseTokenURI = newBaseURI;
    }
    /// @dev Prevent all transfers after mint (Soulbound)
    function _update(
        address to,
        uint256 tokenId,
        address auth
    ) internal override returns (address) {
        address from = _ownerOf(tokenId);

        // Allow minting only (from == address(0))
        if (from != address(0) && to != address(0)) {
            revert("Soulbound token");
        }

        return super._update(to, tokenId, auth);
    }

    function approve(
        address,
        uint256
    ) public pure override {
        revert("Soulbound token");
    }

    function setApprovalForAll(
        address,
        bool
    ) public pure override {
        revert("Soulbound token");
    }

    receive() external payable {
        revert("Use mint()");
    }
}
