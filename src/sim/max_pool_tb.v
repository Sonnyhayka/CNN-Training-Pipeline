`timescale 1ns / 1ps

module max_pool_tb;
    localparam DATA_SIZE = 8;
    localparam IMAGE_WIDTH = 6;
    localparam IMAGE_HEIGHT = 4;
    localparam FRAME_PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam FRAME_OUTPUTS = (IMAGE_WIDTH/2)*(IMAGE_HEIGHT/2);
    localparam NUM_FRAMES = 2;
    localparam TOTAL_PIXELS = NUM_FRAMES*FRAME_PIXELS;
    localparam TOTAL_OUTPUTS = NUM_FRAMES*FRAME_OUTPUTS;
    localparam STALL_AT = 10;
    localparam STALL_LEN = 3;

    reg clk, rst;
    reg in_valid;
    reg signed [(DATA_SIZE-1):0] in_pixel;
    wire signed [(DATA_SIZE-1):0] out_pixel;
    wire out_valid;

    reg signed [(DATA_SIZE-1):0] image [0:(TOTAL_PIXELS-1)];
    reg signed [(DATA_SIZE-1):0] expected [0:(TOTAL_OUTPUTS-1)];
    reg signed [(DATA_SIZE-1):0] captured [0:(TOTAL_OUTPUTS-1)];
    integer cap_count;
    integer error_count;
    integer i, f, pr, pc, base;
    integer stall;
    reg signed [(DATA_SIZE-1):0] m;

    max_pool #(.DATA_SIZE(DATA_SIZE), .IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel),
        .out_pixel(out_pixel), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    always @(negedge clk) begin
        if (!rst && out_valid) begin
            if (cap_count < TOTAL_OUTPUTS) begin
                captured[cap_count] = out_pixel;
            end
            cap_count = cap_count + 1;
        end
    end

    initial begin
        error_count = 0;
        cap_count = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        for (i = 0; i < TOTAL_PIXELS; i = i + 1) begin
            image[i] = ((i*37 + 11) % 256) - 128;
        end
        for (f = 0; f < NUM_FRAMES; f = f + 1) begin
            for (pr = 0; pr < IMAGE_HEIGHT/2; pr = pr + 1) begin
                for (pc = 0; pc < IMAGE_WIDTH/2; pc = pc + 1) begin
                    base = f*FRAME_PIXELS + 2*pr*IMAGE_WIDTH + 2*pc;
                    m = image[base];
                    if (image[base+1] > m) m = image[base+1];
                    if (image[base+IMAGE_WIDTH] > m) m = image[base+IMAGE_WIDTH];
                    if (image[base+IMAGE_WIDTH+1] > m) m = image[base+IMAGE_WIDTH+1];
                    expected[f*FRAME_OUTPUTS + pr*(IMAGE_WIDTH/2) + pc] = m;
                end
            end
        end
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        for (i = 0; i < TOTAL_PIXELS; i = i + 1) begin
            if (i == STALL_AT) begin
                in_valid = 0;
                for (stall = 0; stall < STALL_LEN; stall = stall + 1) begin
                    @(negedge clk);
                end
            end
            in_valid = 1;
            in_pixel = image[i];
            @(negedge clk);
        end
        in_valid = 0;
        @(negedge clk);
        @(negedge clk);
        if (cap_count !== TOTAL_OUTPUTS) begin
            $display("captured %0d outputs expected %0d", cap_count, TOTAL_OUTPUTS);
            error_count = error_count + 1;
        end
        for (i = 0; i < TOTAL_OUTPUTS; i = i + 1) begin
            if (i < cap_count && captured[i] !== expected[i]) begin
                $display("output %0d got %0d expected %0d", i, captured[i], expected[i]);
                error_count = error_count + 1;
            end
        end
        if (error_count != 0) begin
            $fatal(1, "max_pool_tb failed with %0d errors", error_count);
        end
        $display("max_pool_tb passed %0d pooled outputs", cap_count);
        $finish;
    end
endmodule
