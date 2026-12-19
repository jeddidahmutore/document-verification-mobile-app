require("@nomicfoundation/hardhat-toolbox");

const { SEPOLIA_RPC_URL, DEPLOYER_PRIVATE_KEY } = process.env;

module.exports = {
  solidity: { version: "0.8.24", settings: { optimizer: { enabled: true, runs: 200 } } },
  networks: {
    sepolia: SEPOLIA_RPC_URL && DEPLOYER_PRIVATE_KEY
      ? { url: SEPOLIA_RPC_URL, accounts: [DEPLOYER_PRIVATE_KEY] }
      : { url: "https://rpc.sepolia.org", accounts: [] },
  },
};
