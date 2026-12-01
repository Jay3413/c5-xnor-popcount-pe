// Signed-binary dot product followed by the example inference affine transform.
module pe_baseline (
    input  wire [63:0] x,
    input  wire [63:0] w,
    output wire        y
);
    wire [63:0] match_bits = ~(x ^ w);
    wire [6:0] partial_count [0:64];
    assign partial_count[0] = 7'd0;

    genvar i;
    generate
        for (i = 0; i < 64; i = i + 1) begin : count_one_bit
            assign partial_count[i+1] = partial_count[i] + {6'b0, match_bits[i]};
        end
    endgenerate

    // Nine signed bits cover both 2*count (0..128) and dot (-64..64).
    wire signed [8:0] twice_count = {1'b0, partial_count[64], 1'b0};
    wire signed [8:0] dot = twice_count - 9'sd64;
    // g = 3*dot - 6 ranges from -198 to +186.
    wire signed [9:0] affine = 10'sd3 * dot - 10'sd6;
    assign y = (affine >= 10'sd0);
endmodule
