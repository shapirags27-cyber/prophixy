require("dotenv").config();

const fs = require("fs");
const path = require("path");
const { ethers } = require("ethers");

async function main() {
  const provider = new ethers.providers.JsonRpcProvider(
    process.env.RPC_URL
  );

  const wallet = new ethers.Wallet(
    process.env.PRIVATE_KEY,
    provider
  );

  console.log("Deploying from:", wallet.address);

  const abi = JSON.parse(
    fs.readFileSync(
      path.join(__dirname, "../build/ProphixySBT.abi"),
      "utf8"
    )
  );

  const bytecode =
    "0x" +
    fs.readFileSync(
      path.join(__dirname, "../build/ProphixySBT.bin"),
      "utf8"
    );

  const factory = new ethers.ContractFactory(
    abi,
    bytecode,
    wallet
  );

  // Replace this with your metadata URI before deploying
  const baseURI = "https://YOUR_DOMAIN/metadata";

  console.log("Deploying contract...");

  const contract = await factory.deploy(baseURI);

  console.log("Transaction:", contract.deployTransaction.hash);

  await contract.deployed();

  console.log("--------------------------------");
  console.log("Contract deployed!");
  console.log("Address:", contract.address);
  console.log("--------------------------------");
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
