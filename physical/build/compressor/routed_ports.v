module ports(input clk, input [63:0] x,w, output y);
  supply1 vdd; supply0 vss;
  pe_registered pe(.clk(clk), .x(x), .w(w), .y(y), .VDD(vdd), .VSS(vss));
endmodule
