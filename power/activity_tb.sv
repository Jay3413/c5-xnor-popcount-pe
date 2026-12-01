`timescale 1ns/1ps
module activity_tb;
    parameter N = 1024;
    bit clk;
    reg [63:0] x, w;
    wire y;
    reg [128:0] tx [0:N-1];
    pe_registered dut(.clk(clk), .x(x), .w(w), .y(y));
    string vecfile, wavefile;
    real period;
    integer index;
    initial begin
        if (!$value$plusargs("VEC=%s",vecfile) ||
            !$value$plusargs("VCD=%s",wavefile) ||
            !$value$plusargs("PERIOD=%f",period)) $fatal;
        $readmemh(vecfile, tx);
        // Warm up with the end of the cyclic sequence before starting the VCD.
        for (index = N-2; index < N; index = index + 1) begin
            {x,w} = tx[index][127:0];
            #(period/2.0) clk = 1;
            #(period/2.0) clk = 0;
        end
        $dumpfile(wavefile);
        $dumpvars(0, dut);
        for (index = 0; index < N; index = index + 1) begin
            {x,w} = tx[index][127:0];
            #(period/2.0) clk = 1;
            #1;
            if (y !== tx[(N+index-1)%N][128])
                $fatal(1, "gate mismatch at index %0d", index);
            #(period/2.0-1) clk = 0;
        end
        $display("Gate simulation passed: %0d valid dots, period %0.3f ns", N, period);
        $finish;
    end
endmodule
