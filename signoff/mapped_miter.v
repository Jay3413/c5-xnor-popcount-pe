// Compare digital behavior after library mapping and physical optimization.
module mapped_miter(input clk,input [63:0] x,w,output match);
  wire ym,yr;
  mapped gold(.clk(clk),.x(x),.w(w),.y(ym));
  routed gate(.clk(clk),.x(x),.w(w),.y(yr));
  assign match = (ym == yr);
endmodule
