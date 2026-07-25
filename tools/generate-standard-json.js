const fs = require("fs");
const path = require("path");

const source = fs.readFileSync(
  path.join(__dirname, "../contracts/ProphixySBT.sol"),
  "utf8"
);

const input = {
  language: "Solidity",
  sources: {
    "contracts/ProphixySBT.sol": {
      content: source
    }
  },
  settings: {
    optimizer: {
      enabled: false,
      runs: 200
    },
    outputSelection: {
      "*": {
        "*": [
          "abi",
          "evm.bytecode",
          "metadata"
        ]
      }
    }
  }
};

fs.writeFileSync(
  "standard-input.json",
  JSON.stringify(input, null, 2)
);

console.log("✓ standard-input.json created");
