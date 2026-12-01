`timescale 1ns/1ps
module tb;
    reg [63:0] x, w;
    reg expected;
    wire baseline_y, compressor_y;
    pe_baseline   baseline   (.x(x), .w(w), .y(baseline_y));
    pe_compressor compressor (.x(x), .w(w), .y(compressor_y));

    integer fd, status, n;
    string filepath;
    initial begin
        if (!$value$plusargs("VECTORS=%s", filepath)) $fatal(1, "Missing +VECTORS");
        fd = $fopen(filepath, "r");
        if (!fd) $fatal(1, "Cannot read %s", filepath);
        n = 0;
        status = $fscanf(fd, "%h %h %b", x, w, expected);
        while (status == 3) begin
            #1;
            if (baseline_y !== expected || compressor_y !== expected)
                $fatal(1, "vector %0d x=%h w=%h oracle=%b base=%b proposed=%b",
                       n, x, w, expected, baseline_y, compressor_y);
            n = n + 1;
            status = $fscanf(fd, "%h %h %b", x, w, expected);
        end
        if (!$feof(fd) || n != 3088) $fatal(1, "Malformed vector file, rows=%0d", n);
        $fclose(fd);
        $display("RTL passed: %0d vectors per design", n);
        $finish;
    end
endmodule
