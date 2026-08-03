`timescale 1ns / 1ps

module cnn_pipeline
    #(parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10,
      parameter DATA_SIZE = 8,
      parameter WINDOW = 5,
      parameter KDATA = 8,
      parameter SHIFT = 8)(

    input wire clk, rst,
    input wire [(DATA_SIZE-1):0] in_pixel,
    output wire in_ready,
    input wire kernel_load,
    input wire [(KDATA*WINDOW*WINDOW-1):0] kernel_flat,

    output wire [(DATA_SIZE-1):0] feature_pixel,
    output wire feature_valid
    );

    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam ACC_WIDTH = DATA_SIZE + 1 + KDATA + $clog2(WINDOW*WINDOW);

    wire [(DATA_SIZE-1):0] padded_pixel;
    wire [(DATA_SIZE*(WINDOW-1)-1):0] line_taps_flat;
    wire [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat;
    wire window_valid;
    wire signed [(ACC_WIDTH-1):0] sum_out;
    wire sum_valid;
    wire signed [(ACC_WIDTH-1):0] relu_out;
    wire relu_valid;

    zero_pad #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) PAD_STAGE (
        .clk(clk), .rst(rst),
        .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(padded_pixel)
    );

    line_buffer #(.IMAGE_WIDTH(PADDED_WIDTH), .DATA_SIZE(DATA_SIZE), .NUM_TAPS(WINDOW-1)) LB (
        .clk(clk), .rst(rst),
        .pixel_in(padded_pixel),
        .buffer_out_flat(line_taps_flat)
    );

    sliding_window_gen #(.IMAGE_WIDTH(PADDED_WIDTH), .IMAGE_HEIGHT(PADDED_HEIGHT), .WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE)) WG (
        .clk(clk), .rst(rst),
        .line_taps_flat(line_taps_flat),
        .live_pixel(padded_pixel),
        .window_flat(window_flat),
        .window_valid(window_valid)
    );

    conv_block #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .KDATA(KDATA)) MAC (
        .clk(clk), .rst(rst),
        .kernel_load(kernel_load), .kernel_flat(kernel_flat),
        .window_flat(window_flat), .window_valid(window_valid),
        .sum_out(sum_out), .sum_valid(sum_valid)
    );

    relu #(.DATA_SIZE(ACC_WIDTH)) ACT (
        .clk(clk), .rst(rst),
        .in_valid(sum_valid), .in(sum_out),
        .out(relu_out), .out_valid(relu_valid)
    );

    requantize #(.IN_WIDTH(ACC_WIDTH), .OUT_WIDTH(DATA_SIZE), .SHIFT(SHIFT)) RQ (
        .clk(clk), .rst(rst),
        .in_valid(relu_valid), .in(relu_out),
        .out(feature_pixel), .out_valid(feature_valid)
    );
endmodule
