`timescale 1ns / 1ps

module zero_pad_tb();
    localparam IMAGE_WIDTH = 6;
    localparam IMAGE_HEIGHT = 5;
    localparam DATA_SIZE = 8;
    localparam WINDOW = 3;
    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam RASTER = PADDED_WIDTH*PADDED_HEIGHT;

    integer p, prow, pcol, real_index, error_count;
    reg clk, rst;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    wire [(DATA_SIZE-1):0] out_pixel;

    reg [(DATA_SIZE-1):0] expected_pixel [0:(RASTER-1)];
    reg expected_border [0:(RASTER-1)];

    zero_pad #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) DUT (
        .clk(clk), .rst(rst),
        .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(out_pixel)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst = 1;
        in_pixel = 0;
        error_count = 0;
        real_index = 0;
        for (p = 0; p < RASTER; p = p + 1) begin
            prow = p / PADDED_WIDTH;
            pcol = p % PADDED_WIDTH;
            if (prow < PAD || prow >= IMAGE_HEIGHT+PAD || pcol < PAD || pcol >= IMAGE_WIDTH+PAD) begin
                expected_border[p] = 1;
                expected_pixel[p] = 0;
            end else begin
                expected_border[p] = 0;
                expected_pixel[p] = real_index;
                real_index = real_index + 1;
            end
        end

        #10;
        rst = 0;

        for (p = 0; p < RASTER; p = p + 1) begin
            in_pixel = expected_pixel[p];
            #1;
            if (in_ready !== ~expected_border[p]) begin
                error_count = error_count + 1;
            end
            if (out_pixel !== expected_pixel[p]) begin
                error_count = error_count + 1;
            end
            @(posedge clk);
        end

        if (real_index != IMAGE_WIDTH*IMAGE_HEIGHT) begin
            error_count = error_count + 1;
        end

        if (error_count != 0) begin
            $fatal(1, "zero_pad failed with %0d errors", error_count);
        end
        $finish;
    end
endmodule
