`timescale 1ns / 1ps

module relu_tb;
    localparam DATA_SIZE = 8;
    localparam NUM_VECTORS = 64;

    reg clk, rst;
    reg in_valid;
    reg signed [(DATA_SIZE-1):0] in;
    wire signed [(DATA_SIZE-1):0] out;
    wire out_valid;

    integer i;
    integer error_count;
    integer prev_in;
    reg prev_valid;
    reg signed [(DATA_SIZE-1):0] exp_out;

    relu #(.DATA_SIZE(DATA_SIZE)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in(in),
        .out(out), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    initial begin
        error_count = 0;
        rst = 1;
        in_valid = 0;
        in = 0;
        prev_valid = 0;
        prev_in = 0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        for (i = 0; i <= NUM_VECTORS; i = i + 1) begin
            @(negedge clk);
            if (out_valid !== prev_valid) begin
                $display("vector %0d out_valid got %b expected %b", i, out_valid, prev_valid);
                error_count = error_count + 1;
            end
            if (prev_valid) begin
                exp_out = (prev_in < 0) ? 0 : prev_in;
                if (out !== exp_out) begin
                    $display("vector %0d input %0d got %0d expected %0d", i, prev_in, out, exp_out);
                    error_count = error_count + 1;
                end
            end
            if (i < NUM_VECTORS && (i % 5 != 3)) begin
                in_valid = 1;
                in = ((i*13) % 256) - 128;
                prev_valid = 1;
                prev_in = ((i*13) % 256) - 128;
            end else begin
                in_valid = 0;
                prev_valid = 0;
            end
        end
        if (error_count != 0) begin
            $fatal(1, "relu_tb failed with %0d errors", error_count);
        end
        $display("relu_tb passed %0d vectors against golden model", NUM_VECTORS);
        $finish;
    end
endmodule
