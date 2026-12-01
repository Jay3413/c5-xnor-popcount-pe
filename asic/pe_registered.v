// Define USE_COMPRESSOR for the proposed implementation.
module pe_registered (
    input wire clk,
    input wire [63:0] x, w,
    output reg y
);
    reg [63:0] x_q, w_q;
    wire y_comb;
    always @(posedge clk) begin
        x_q <= x;
        w_q <= w;
        y <= y_comb;
    end
`ifdef USE_COMPRESSOR
    pe_compressor core (.x(x_q), .w(w_q), .y(y_comb));
`else
    pe_baseline core (.x(x_q), .w(w_q), .y(y_comb));
`endif
endmodule
