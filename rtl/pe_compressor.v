// Compress triples of words in parallel. The bitwise sum and shifted
// majority retain their total without propagating carries across bit positions.
// Every intermediate word is nonnegative and all words sum to <= 64;
// therefore no nonzero bit is lost at the 7-bit boundary.
module pe_csa_layer #(parameter INPUTS = 3) (
    input wire [7*INPUTS-1:0] words,
    output wire [7*(INPUTS-INPUTS/3)-1:0] reduced
);
    localparam TRIPLES = INPUTS / 3;
    genvar i;
    generate
        for (i = 0; i < TRIPLES; i = i + 1) begin : compress
            wire [6:0] a = words[7*(3*i)   +: 7];
            wire [6:0] b = words[7*(3*i+1) +: 7];
            wire [6:0] c = words[7*(3*i+2) +: 7];
            wire [6:0] a_xor_b = a ^ b;
            wire [6:0] majority = (a & b) | (a_xor_b & c);
            assign reduced[7*(2*i)   +: 7] = a_xor_b ^ c;
            assign reduced[7*(2*i+1) +: 7] = majority << 1;
        end
        for (i = 0; i < INPUTS % 3; i = i + 1) begin : pass_remainder
            assign reduced[7*(2*TRIPLES+i) +: 7] = words[7*(3*TRIPLES+i) +: 7];
        end
    endgenerate
endmodule

module pe_compressor (
    input  wire [63:0] x,
    input  wire [63:0] w,
    output wire        y
);
    wire [63:0] match_bits = ~(x ^ w);
    wire [64*7-1:0] words64;
    genvar bit_index;
    generate
        for (bit_index = 0; bit_index < 64; bit_index = bit_index + 1) begin : lanes
            assign words64[7*bit_index +: 7] = {6'b0, match_bits[bit_index]};
        end
    endgenerate

    wire [43*7-1:0] words43;
    wire [29*7-1:0] words29;
    wire [20*7-1:0] words20;
    wire [14*7-1:0] words14;
    wire [10*7-1:0] words10;
    wire [ 7*7-1:0] words7;
    wire [ 5*7-1:0] words5;
    wire [ 4*7-1:0] words4;
    wire [ 3*7-1:0] words3;
    wire [ 2*7-1:0] words2;

    pe_csa_layer #(64) s1  (words64, words43);
    pe_csa_layer #(43) s2  (words43, words29);
    pe_csa_layer #(29) s3  (words29, words20);
    pe_csa_layer #(20) s4  (words20, words14);
    pe_csa_layer #(14) s5  (words14, words10);
    pe_csa_layer #(10) s6  (words10, words7);
    pe_csa_layer #(7)  s7  (words7,  words5);
    pe_csa_layer #(5)  s8  (words5,  words4);
    pe_csa_layer #(4)  s9  (words4,  words3);
    pe_csa_layer #(3)  s10 (words3,  words2);

    wire [6:0] count = words2[6:0] + words2[13:7];
    // 3*(2*count - 64)-6 >= 0 iff count >= 33. A tie yields 1.
    assign y = (count >= 7'd33);
endmodule
