#!/usr/bin/env bash
# Reproduce everything: compile, local trusted setup, honest and exploit proofs, verification.
# Needs nix (for circom and node). Run: ./run.sh
set -euo pipefail
cd "$(dirname "$0")"
sj() { nix shell nixpkgs#nodejs -c node node_modules/snarkjs/build/cli.cjs "$@"; }
[ -d node_modules/snarkjs ] || nix shell nixpkgs#nodejs -c npm install --no-fund --no-audit
mkdir -p build proofs
for c in kash_comp kash_comp_fixed; do
  nix shell nixpkgs#circom -c circom "circuits/$c.circom" --r1cs --wasm -o build >/dev/null
done
if [ ! -f build/pot.ptau ]; then
  sj powersoftau new bn128 9 build/pot_0.ptau >/dev/null
  sj powersoftau contribute build/pot_0.ptau build/pot_1.ptau --name=local -e="$RANDOM$RANDOM$RANDOM" >/dev/null
  sj powersoftau prepare phase2 build/pot_1.ptau build/pot.ptau >/dev/null
fi
for c in kash_comp kash_comp_fixed; do
  sj groth16 setup "build/$c.r1cs" build/pot.ptau "build/${c}_0.zkey" >/dev/null
  sj zkey contribute "build/${c}_0.zkey" "build/$c.zkey" --name=local -e="$RANDOM$RANDOM" >/dev/null
  sj zkey export verificationkey "build/$c.zkey" "build/${c}_vk.json" >/dev/null
done
for c in kash_comp kash_comp_fixed; do
  for i in honest exploit; do
    w="build/${c}_${i}.wtns"
    if nix shell nixpkgs#nodejs -c node "build/${c}_js/generate_witness.js" "build/${c}_js/$c.wasm" "inputs/$i.json" "$w" >/dev/null 2>&1; then
      sj groth16 prove "build/$c.zkey" "$w" "proofs/${c}_${i}.proof.json" "proofs/${c}_${i}.public.json" >/dev/null
      v=$(sj groth16 verify "build/${c}_vk.json" "proofs/${c}_${i}.public.json" "proofs/${c}_${i}.proof.json" 2>&1 | grep -o "OK!\|Invalid proof" || true)
      echo "$c / $i: witness OK, proof ${v:-?}, public total = $(tr -d '[]\n" ' < "proofs/${c}_${i}.public.json")"
    else
      echo "$c / $i: witness REJECTED (constraints not satisfied)"
    fi
  done
done
