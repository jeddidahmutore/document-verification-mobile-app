# VeriDoc: Blockchain Document Verification

![CI](https://github.com/jephtahmutore/document-verification-mobile-app/actions/workflows/ci.yml/badge.svg)
![Flutter](https://img.shields.io/badge/Flutter-3-02569B?logo=flutter)
![Solidity](https://img.shields.io/badge/Solidity-0.8.24-363636?logo=solidity)
![Ethereum](https://img.shields.io/badge/Ethereum-Sepolia-3C3C3D?logo=ethereum)

Fake certificates, transcripts and licences are a real problem in Southern Africa. Employers and universities verify documents by phoning or emailing the issuer, which can take weeks. **VeriDoc** lets an institution anchor a document's SHA-256 fingerprint on Ethereum, so anyone can check that a file is genuine in seconds, without contacting the issuer and without the document ever leaving their phone.

| Home | Authentic | Revoked | Not found |
|---|---|---|---|
| ![home](docs/screenshots/01_home.png) | ![authentic](docs/screenshots/03_verify_authentic.png) | ![revoked](docs/screenshots/04_verify_revoked.png) | ![not found](docs/screenshots/05_verify_not_found.png) |
| **Verify** | **Issue** | **Records** | **Settings** |
| ![verify](docs/screenshots/02_verify.png) | ![issue](docs/screenshots/06_issue.png) | ![records](docs/screenshots/07_records.png) | ![settings](docs/screenshots/08_settings.png) |

The screenshots are taken automatically by CI from the web build on every push.

## How it works

```mermaid
sequenceDiagram
    participant I as Issuer (university)
    participant C as DocumentRegistry contract
    participant H as Holder (graduate)
    participant V as Verifier (employer)
    I->>I: SHA-256 of the signed PDF
    I->>C: issue(hash, "Degree certificate")
    I->>H: sends the PDF as usual
    H->>V: shares the PDF
    V->>V: VeriDoc hashes the file on the device
    V->>C: verify(hash) (free, read only)
    C-->>V: valid / revoked / not found + issuer name and date
```

1. **Only fingerprints go on chain.** A SHA-256 hash cannot be reversed into the document, and names and grades stay with the issuer. This keeps personal data off a public blockchain.
2. **Any change breaks the match.** Editing one character of a PDF produces a completely different fingerprint, so tampered files show as *not found*.
3. **Issuers are approved.** Only addresses the contract owner adds as issuers can anchor documents, so a forger cannot register their own fake.
4. **Revocation is public.** If a certificate is withdrawn, the issuer revokes it and every future check shows it as revoked.

## Features

| Screen | What it does |
|---|---|
| **Home** | Ledger statistics, how it works, recently anchored documents |
| **Verify** | Pick a file or paste a fingerprint, then see *Authentic*, *Revoked* or *No record found* with issuer, document type and dates |
| **Issue** | Institutions choose a PDF, add the document type, title and holder, and anchor it |
| **Records** | Every anchored document with its status, plus revocation with confirmation |
| **Settings** | Switch between the offline **demo ledger** and the live **Ethereum Sepolia** contract |

## Smart contract

[`blockchain/contracts/DocumentRegistry.sol`](blockchain/contracts/DocumentRegistry.sol)

| Function | Who | Purpose |
|---|---|---|
| `addIssuer(address, name)` / `deactivateIssuer(address)` | Owner | Manage approved institutions |
| `issue(bytes32 hash, string docType)` | Active issuer | Anchor a fingerprint (once only) |
| `revoke(bytes32 hash)` | Original issuer | Withdraw a document |
| `verify(bytes32 hash)` | Anyone, free | Returns exists, revoked, issuer, issuer name, dates and type |

It uses custom errors (cheaper than revert strings) and events for every state change, so an indexer or explorer can rebuild the full history. Seven Hardhat tests cover issuing, verifying, double issue, revocation rules and access control.

## Run it

**App** (Flutter 3.27 or newer):

```bash
git clone https://github.com/jephtahmutore/document-verification-mobile-app.git
cd document-verification-mobile-app
flutter pub get
flutter run -d chrome        # or an Android device or emulator
flutter test
```

The app starts on the **demo ledger**, so you can try *Verify* with the sample buttons straight away.

**Contract:**

```bash
cd blockchain
npm install
npx hardhat test

# deploy to Sepolia (needs a funded test wallet)
export SEPOLIA_RPC_URL=https://ethereum-sepolia-rpc.publicnode.com
export DEPLOYER_PRIVATE_KEY=0x...
export ISSUER_NAME="ZCAS University"
npm run deploy:sepolia
```

Then open **Settings** in the app, choose *Ethereum Sepolia*, paste the contract address and, to issue documents, the issuer's test key.

## Project structure

```
blockchain/
  contracts/DocumentRegistry.sol   the smart contract
  test/                            Hardhat tests
  scripts/deploy.js                deployment script
lib/
  main.dart                        app shell and routes
  services/hashing.dart            SHA-256 fingerprints
  services/ledger.dart             ledger interface
  services/demo_ledger.dart        offline ledger with sample data
  services/ethereum_ledger.dart    web3dart client for the contract
  screens/                         home, verify, issue, records, settings
  widgets/                         result card and shared widgets
test/                              unit and widget tests
tool/screenshots.mjs               Playwright screenshots for the README
```

## Design decisions

* **Hash on the device.** The verifier never uploads the document anywhere, which matters for transcripts and identity documents.
* **Demo ledger behind an interface.** `DemoLedger` and `EthereumLedger` both implement `DocumentLedger`, so the screens do not know which one they use. This makes the app testable and lets anyone try it without a wallet.
* **Sepolia testnet.** Fees on Ethereum mainnet would be too high for a council or college. A production version would use a low cost layer 2 network such as Polygon or Base, which needs no contract changes.

## Roadmap

* QR code on printed certificates that opens VeriDoc with the fingerprint filled in
* Batch issuing of a whole graduating class in one transaction with a Merkle root
* Rebuilding the records list from contract events

## Author

**Jeddidah Jephtah Mutore**, software engineer, Zimbabwe. [github.com/jephtahmutore](https://github.com/jephtahmutore)
