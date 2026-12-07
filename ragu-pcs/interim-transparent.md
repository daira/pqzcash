# Transparent protocol

Transparent funds are protected only by ECDSA over secp256k1, which a large enough quantum computer
breaks. The interim protocol's transparent part lets a transparent output be spent with a
post-quantum signature. It is specified in draft ZIPs that are under review:

- [zcash/zips#1520](https://github.com/zcash/zips/pull/1520), "Bonsai, a post-quantum transparent
  signature scheme". Bonsai is the hash-based signature scheme that post-quantum transparent outputs
  are spent with. It keeps the structure of SLH-DSA, with parameters sized so that a hardware wallet
  can set up a key and sign within seconds.
- [zcash/zips#1521](https://github.com/zcash/zips/pull/1521), "Post-Quantum Transparent Key and
  Address Derivation". It specifies how a signer derives Bonsai keys through ZIP 32, the receivers
  and addresses of those keys, and the window of key indices that a wallet issues and watches.

Both build on the draft "Post-Quantum Transparent Protocol",
[zcash/zips#1518](https://github.com/zcash/zips/pull/1518).

This page is a draft, and so far only points to those drafts. The study's page on
[Bonsai](auth-bonsai.md) prices a Bonsai verifier as a circuit.
