// The circuit published on kash.bot/careers/zkp-engineer, verbatim, plus the one line it needs
// to compile: the circomlib include (without it, GreaterEqThan/LessEqThan are undefined).
pragma circom 2.1.4;
include "../node_modules/circomlib/circuits/comparators.circom";

template KashComp() {
    signal input  base;     // base salary, USD
    signal input  tokens;   // notional token allocation, USD
    signal output total;
    // Public constraints:
    component lo  = GreaterEqThan(32);
    component hi  = LessEqThan(32);
    lo.in[0] <== base + tokens;
    lo.in[1] <== 250000;
    hi.in[0] <== base + tokens;
    hi.in[1] <== 300000;
    lo.out === 1;
    hi.out === 1;
    total <== base + tokens;
}
component main = KashComp();
