`timescale 1ns / 1ps

module requantize_tb();
    localparam IN_WIDTH = 22;
    localparam OUT_WIDTH = 8;
    localparam SHIFT = 8;

    integer error_count;
    reg clk, rst, in_valid;
    reg signed [(IN_WIDTH-1):0] in;
    wire [(OUT_WIDTH-1):0] out;
    wire out_valid;

    requantize #(.IN_WIDTH(IN_WIDTH), .OUT_WIDTH(OUT_WIDTH), .SHIFT(SHIFT)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in(in),
        .out(out), .out_valid(out_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check;
        input signed [(IN_WIDTH-1):0] value;
        input [(OUT_WIDTH-1):0] want;
        begin
            in = value;
            @(posedge clk);
            #1;
            if (out !== want) begin
                error_count = error_count + 1;
                $display("requantize: in=%0d want %0d got %0d", value, want, out);
            end
            @(negedge clk);
        end
    endtask

    initial begin
        rst = 1;
        in_valid = 1;
        in = 0;
        error_count = 0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;

        check(0, 0);
        check(127, 0);
        check(128, 1);
        check(255, 1);
        check(256, 1);
        check(383, 1);
        check(384, 2);
        check(65280, 255);
        check(65407, 255);
        check(65408, 255);
        check(2097151, 255);
        check(-1, 0);
        check(-816000, 0);
        check(-2097152, 0);

        in = 1000;
        in_valid = 0;
        @(posedge clk);
        #1;
        if (out_valid !== 1'b0) begin
            error_count = error_count + 1;
            $display("requantize: out_valid stuck high with in_valid low");
        end
        @(negedge clk);
        in_valid = 1;
        @(posedge clk);
        #1;
        if (out_valid !== 1'b1) begin
            error_count = error_count + 1;
            $display("requantize: out_valid did not follow in_valid");
        end
        @(negedge clk);

        if (error_count != 0) begin
            $fatal(1, "requantize failed with %0d errors", error_count);
        end
        $display("requantize passed");
        $finish;
    end
endmodule
