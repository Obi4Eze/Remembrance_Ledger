
# Remembrance Ledger – Digital Legacy Vault

A **Clarity smart contract** built on the **Stacks blockchain** that allows users to securely store **encrypted memories, wills, letters, photos, videos, and documents**. These memories can be scheduled for release at a future time or accessed by recipients under defined conditions.

This project is designed as a **digital legacy vault**, ensuring that important personal messages and documents are preserved and shared securely, even beyond one’s lifetime.

---

##  Features

* **Create Encrypted Memories** – Store letters, wills, photos, videos, and documents with encrypted content.
* **Time-Locked Release** – Memories can only be accessed by the recipient after a set block height (release-time).
* **Emergency Release** – Creators can release content early in urgent cases.
* **Access Logs** – Every recipient access is logged with timestamp and count.
* **Role-Based Access** – Only the creator or designated recipient can view full content.
* **Contract Fee** – Enforces a small STX fee per memory creation, adjustable by contract owner.
* **Public/Private Views** – Non-recipients can only see limited metadata about a memory.

---

##  Memory Types

* `u1` → Letter
* `u2` → Will
* `u3` → Photo
* `u4` → Video
* `u5` → Document

---

##  Contract Data Structures

* **`memories`** – Stores all memory entries with metadata and encryption details.
* **`user-memories`** – Maps creators to their created memory IDs.
* **`recipient-memories`** – Maps recipients to memory IDs they will receive.
* **`memory-access-log`** – Tracks when and how often memories are accessed.

---

##  Public Functions

### `create-memory`

Create a new encrypted memory.

* Requires paying the contract fee.
* Validates memory type, recipient, and release-time.

### `release-memory`

Release a memory (by creator or automatically when release-time is reached).

### `access-memory`

Recipient accesses released memory. Increments access count and logs access.

### `update-contract-fee`

Contract owner updates the creation fee.

### `emergency-release`

Creator immediately releases a memory before scheduled time.

---

## Read-Only Functions

* **`get-memory`** → View memory details.

  * Creators and released recipients see full content.
  * Others only see metadata (no encrypted content).
* **`get-user-memories`** → Fetch list of memories created by a user.
* **`get-recipient-memories`** → Fetch list of memories assigned to a recipient.
* **`get-contract-stats`** → Contract-wide statistics: total memories, fee, owner.
* **`is-memory-ready-for-release`** → Check if a memory has reached release-time.

---

##  Error Codes

* **`u100`** → Not authorized.
* **`u101`** → Memory not found.
* **`u102`** → Invalid recipient (cannot be self).
* **`u103`** → Memory already released.
* **`u104`** → Release-time not reached.
* **`u105`** → Invalid memory type.
* **`u999`** → Memory list capacity exceeded.

---

## Example Flow

1. **Creator stores memory** → Encrypts content off-chain → Calls `create-memory` with recipient, encrypted data, and release-time.
2. **Waiting period** → Memory is locked until block-height ≥ release-time.
3. **Release** → Creator manually releases or blockchain time unlocks.
4. **Recipient access** → Recipient calls `access-memory`, retrieves encrypted data, and decrypts it off-chain.
5. **Access logs update** → Contract records timestamp and access count.

---

##  Security & Privacy

* All sensitive content (`encrypted-content` and `encrypted-key`) is stored **encrypted**.
* Only recipients can access released content.
* Smart contract only stores encrypted data – decryption happens off-chain.

---

##  Deployment Notes

* Written in **Clarity** for the **Stacks blockchain**.
* Requires sufficient STX balance to pay memory creation fees.
* Ensure all encryption and decryption is handled **off-chain** before interacting with the contract.

---

## Use Cases

* Digital Wills & Testament Management
* Time-Capsule Letters for Family/Friends
* Secure Photo & Video Legacy Storage
* Posthumous Message Delivery
* Private Document Archival with Delayed Release

