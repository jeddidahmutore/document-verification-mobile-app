// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title DocumentRegistry
/// @notice Lets approved institutions anchor the SHA-256 fingerprint of a document
///         (certificate, transcript, licence) so anyone can verify it later
///         without contacting the issuer. Only the hash and a document type are
///         stored on chain. Personal data never leaves the issuer.
contract DocumentRegistry {
    struct Issuer {
        string name;
        bool active;
    }

    struct Record {
        address issuer;
        uint64 issuedAt;
        uint64 revokedAt;
        string docType;
    }

    address public owner;
    mapping(address => Issuer) public issuers;
    mapping(bytes32 => Record) private records;
    uint256 public totalIssued;

    event IssuerAdded(address indexed issuer, string name);
    event IssuerDeactivated(address indexed issuer);
    event DocumentIssued(bytes32 indexed docHash, address indexed issuer, string docType);
    event DocumentRevoked(bytes32 indexed docHash, address indexed issuer);
    event OwnershipTransferred(address indexed previousOwner, address indexed newOwner);

    error NotOwner();
    error NotActiveIssuer();
    error AlreadyIssued();
    error UnknownDocument();
    error NotDocumentIssuer();
    error AlreadyRevoked();
    error ZeroAddress();

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    modifier onlyActiveIssuer() {
        if (!issuers[msg.sender].active) revert NotActiveIssuer();
        _;
    }

    constructor() {
        owner = msg.sender;
        emit OwnershipTransferred(address(0), msg.sender);
    }

    function transferOwnership(address newOwner) external onlyOwner {
        if (newOwner == address(0)) revert ZeroAddress();
        emit OwnershipTransferred(owner, newOwner);
        owner = newOwner;
    }

    function addIssuer(address issuer, string calldata name) external onlyOwner {
        if (issuer == address(0)) revert ZeroAddress();
        issuers[issuer] = Issuer(name, true);
        emit IssuerAdded(issuer, name);
    }

    function deactivateIssuer(address issuer) external onlyOwner {
        issuers[issuer].active = false;
        emit IssuerDeactivated(issuer);
    }

    /// @notice Anchor a document fingerprint. Fails if the hash was already issued.
    function issue(bytes32 docHash, string calldata docType) external onlyActiveIssuer {
        if (records[docHash].issuer != address(0)) revert AlreadyIssued();
        records[docHash] = Record(msg.sender, uint64(block.timestamp), 0, docType);
        totalIssued += 1;
        emit DocumentIssued(docHash, msg.sender, docType);
    }

    /// @notice Revoke a document, for example a certificate withdrawn for misconduct.
    function revoke(bytes32 docHash) external {
        Record storage r = records[docHash];
        if (r.issuer == address(0)) revert UnknownDocument();
        if (r.issuer != msg.sender) revert NotDocumentIssuer();
        if (r.revokedAt != 0) revert AlreadyRevoked();
        r.revokedAt = uint64(block.timestamp);
        emit DocumentRevoked(docHash, msg.sender);
    }

    /// @notice Check a fingerprint. Free to call, no transaction needed.
    function verify(bytes32 docHash)
        external
        view
        returns (
            bool exists,
            bool revoked,
            address issuer,
            string memory issuerName,
            uint64 issuedAt,
            uint64 revokedAt,
            string memory docType
        )
    {
        Record storage r = records[docHash];
        if (r.issuer == address(0)) {
            return (false, false, address(0), "", 0, 0, "");
        }
        return (true, r.revokedAt != 0, r.issuer, issuers[r.issuer].name, r.issuedAt, r.revokedAt, r.docType);
    }
}
