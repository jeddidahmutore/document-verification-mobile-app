// Deploys the registry and approves a first issuer.
// Usage: npx hardhat run scripts/deploy.js --network sepolia
const { ethers } = require("hardhat");

async function main() {
  const [deployer] = await ethers.getSigners();
  const registry = await ethers.deployContract("DocumentRegistry");
  await registry.waitForDeployment();
  console.log("DocumentRegistry deployed to", await registry.getAddress());

  const issuerName = process.env.ISSUER_NAME || "Demo University";
  await (await registry.addIssuer(deployer.address, issuerName)).wait();
  console.log(`Approved ${deployer.address} as issuer "${issuerName}"`);
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
