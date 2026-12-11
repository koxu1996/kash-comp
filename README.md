# KashComp: solving (and breaking) the salary circuit

[kash.bot/careers/zkp-engineer](https://www.kash.bot/careers/zkp-engineer) encodes the pay range as a
Circom circuit: `base + tokens` must lie in [250,000, 300,000] USD. This repo solves it, and shows the
circuit is underconstrained.

## Solution

Total compensation is $250k–$300k, split between a base salary and a token allocation. An honest witness
(`inputs/honest.json`, base $200k + tokens $75k) proves `total = 275000`.

## Findings

1. **Doesn't compile as published.** `GreaterEqThan`/`LessEqThan` come from circomlib, and the include is
   missing. `circuits/kash_comp.circom` adds only that line.
2. **Underconstrained split (soundness bug).** Only the *sum* is range-checked; `base` and `tokens` are
   free field elements. A "negative" token allocation (p − 725,000 in the BN254 field) wraps the sum back
   into range:

   ```
   base   = 1,000,000
   tokens = p - 725,000      // i.e. -$725k
   total  = 275,000          // passes both comparators
   ```

   The original circuit accepts this witness and produces a Groth16 proof that verifies, so a
   prover can claim a $1M base salary inside a "valid" $275k package. The public output can't tell the
   two apart.
3. **Comparator precondition.** circomlib's `LessThan(n)` assumes both inputs are below 2^n and does not
   check it. Here the sum's range happens to be enforced by the comparators' own bit decomposition, but
   relying on that is fragile; it is the same class of bug as (2).

## Fix

`circuits/kash_comp_fixed.circom` range-checks each part with `Num2Bits(32)`, then compares the sum
(below 2^33) with 33-bit comparators. The exploit witness no longer satisfies the constraints.

## Reproduce

```
./run.sh
```

```
kash_comp / honest: witness OK, proof OK!, public total = 275000
kash_comp / exploit: witness OK, proof OK!, public total = 275000
kash_comp_fixed / honest: witness OK, proof OK!, public total = 275000
kash_comp_fixed / exploit: witness REJECTED (constraints not satisfied)
```

Needs Nix (circom 2.2.3, Node.js); snarkjs 0.7.5 and circomlib 2.0.5 come from npm. The trusted setup is
a local, single-contributor one: fine for a demo, not for production.
