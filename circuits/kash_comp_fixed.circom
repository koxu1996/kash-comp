// Fixed: each part is range-checked on its own, so neither can be "negative" (a huge field element
// that wraps the sum back into range). 32 bits is enough for any USD amount here.
pragma circom 2.1.4;
include "../node_modules/circomlib/circuits/bitify.circom";
include "../node_modules/circomlib/circuits/comparators.circom";

template KashCompFixed() {
    signal input  base;     // base salary, USD
    signal input  tokens;   // notional token allocation, USD
    signal output total;

    component baseBits   = Num2Bits(32);  baseBits.in   <== base;
    component tokensBits = Num2Bits(32);  tokensBits.in <== tokens;

    total <== base + tokens;              // < 2^33, so the comparators' inputs are in range
    component lo = GreaterEqThan(33);  lo.in[0] <== total;  lo.in[1] <== 250000;  lo.out === 1;
    component hi = LessEqThan(33);     hi.in[0] <== total;  hi.in[1] <== 300000;  hi.out === 1;
}
component main = KashCompFixed();
