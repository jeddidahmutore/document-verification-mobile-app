const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("DocumentRegistry", function () {
  let registry, owner, zcas, telone, stranger;
  const hash = ethers.sha256(ethers.toUtf8Bytes("BSc Software Engineering certificate"));

  beforeEach(async function () {
    [owner, zcas, telone, stranger] = await ethers.getSigners();
    registry = await ethers.deployContract("DocumentRegistry");
    await registry.addIssuer(zcas.address, "ZCAS University");
    await registry.addIssuer(telone.address, "TelOne Centre for Learning");
  });

  it("lets an approved issuer anchor a document and anyone verify it", async function () {
    await expect(registry.connect(zcas).issue(hash, "Degree certificate"))
      .to.emit(registry, "DocumentIssued")
      .withArgs(hash, zcas.address, "Degree certificate");

    const r = await registry.connect(stranger).verify(hash);
    expect(r.exists).to.equal(true);
    expect(r.revoked).to.equal(false);
    expect(r.issuerName).to.equal("ZCAS University");
    expect(r.docType).to.equal("Degree certificate");
    expect(await registry.totalIssued()).to.equal(1n);
  });

  it("reports unknown documents as not found", async function () {
    const r = await registry.verify(ethers.ZeroHash);
    expect(r.exists).to.equal(false);
  });

  it("rejects issuing by accounts that are not approved", async function () {
    await expect(registry.connect(stranger).issue(hash, "Fake"))
      .to.be.revertedWithCustomError(registry, "NotActiveIssuer");
  });

  it("rejects issuing the same document twice", async function () {
    await registry.connect(zcas).issue(hash, "Degree certificate");
    await expect(registry.connect(telone).issue(hash, "Copy"))
      .to.be.revertedWithCustomError(registry, "AlreadyIssued");
  });

  it("only the original issuer can revoke, and only once", async function () {
    await registry.connect(zcas).issue(hash, "Degree certificate");
    await expect(registry.connect(telone).revoke(hash))
      .to.be.revertedWithCustomError(registry, "NotDocumentIssuer");
    await expect(registry.connect(zcas).revoke(hash)).to.emit(registry, "DocumentRevoked");
    expect((await registry.verify(hash)).revoked).to.equal(true);
    await expect(registry.connect(zcas).revoke(hash))
      .to.be.revertedWithCustomError(registry, "AlreadyRevoked");
  });

  it("a deactivated issuer can no longer issue", async function () {
    await registry.deactivateIssuer(zcas.address);
    await expect(registry.connect(zcas).issue(hash, "Degree certificate"))
      .to.be.revertedWithCustomError(registry, "NotActiveIssuer");
  });

  it("only the owner manages issuers", async function () {
    await expect(registry.connect(stranger).addIssuer(stranger.address, "Fake University"))
      .to.be.revertedWithCustomError(registry, "NotOwner");
  });
});
