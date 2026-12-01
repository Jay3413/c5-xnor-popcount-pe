`timescale 1ns/1ps
module boundary_tb;
    reg clk = 0;
    reg [63:0] x, w;
    wire y;
    pe_registered dut (.clk(clk), .x(x), .w(w), .y(y));
    always #5 clk = ~clk;

    reg [6:0] p;
    integer seq[0:6];
    integer i, prev, fd;
    string waves, samples;
    initial begin
        if (!$value$plusargs("WAVE=%s", waves) ||
            !$value$plusargs("TABLE=%s", samples)) $fatal(1, "Missing output paths");
        $dumpfile(waves);
        $dumpvars(1, boundary_tb.clk, boundary_tb.x, boundary_tb.w, boundary_tb.p,
                     boundary_tb.y);
        fd = $fopen(samples, "w");
        if (!fd) $fatal(1, "Cannot open sample table");
        $fdisplay(fd, "cycle,rise_ns,input_p,result_for_p,expected,y");
        seq[0] = 0; seq[1] = 31; seq[2] = 32; seq[3] = 33;
        seq[4] = 34; seq[5] = 64; seq[6] = 32;
        w = 64'hffff_ffff_ffff_ffff;
        for (i = 0; i <= 7; i = i + 1) begin
            if (i != 0) @(negedge clk);
            // Hold the final input through one extra capture to read its result.
            if (i < 7) begin
                p = seq[i];
                x = (64'h1 << p) - 64'h1;
                if ($countones(x) != seq[i]) $fatal(1, "Stimulus mismatch");
            end
            @(posedge clk);
            #1; // Sample after nonblocking assignments have settled.
            if (i == 0) begin
                if (y !== 1'bx) $fatal(1, "Expected unknown result on initial capture");
                $fdisplay(fd, "1,5,%0d,,,x", p);
            end else begin
                prev = seq[i-1];
                if (y !== (3*(2*prev-64)-6 >= 0))
                    $fatal(1, "cycle=%0d previous matches=%0d received=%b", i+1, prev, y);
                $fdisplay(fd, "%0d,%0d,%0d,%0d,%0d,%b", i+1, 5+i*10, p, prev,
                          (3*(2*prev-64)-6 >= 0), y);
            end
        end
        @(negedge clk);
        $fclose(fd);
        $display("Registered PE passed 7 checked outputs after initial capture.");
        $finish;
    end
endmodule
