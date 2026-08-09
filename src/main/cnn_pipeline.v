`timescale 1ns / 1ps

module cnn_pipeline
    #(parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10,
      parameter DATA_SIZE = 8,
      parameter WINDOW = 5)(

    input wire clk, rst,
    input wire in_valid,
    input wire [(DATA_SIZE-1):0] in_pixel,
    output wire in_ready,

    output wire signed [(2*DATA_SIZE+5):0] out_pixel,
    output wire out_valid
    );

    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam ACC_WIDTH = 2*DATA_SIZE+6;

    wire [(DATA_SIZE-1):0] padded_pixel;
    wire padded_valid;
    wire [(DATA_SIZE-1):0] buffer_out0, buffer_out1, buffer_out2, buffer_out3;
    wire [(DATA_SIZE-1):0] win00, win01, win02, win03, win04;
    wire [(DATA_SIZE-1):0] win10, win11, win12, win13, win14;
    wire [(DATA_SIZE-1):0] win20, win21, win22, win23, win24;
    wire [(DATA_SIZE-1):0] win30, win31, win32, win33, win34;
    wire [(DATA_SIZE-1):0] win40, win41, win42, win43, win44;
    wire window_valid;
    wire [(ACC_WIDTH-1):0] sum_out;
    reg window_valid_d1;
    wire signed [(ACC_WIDTH-1):0] relu_out;
    wire relu_valid;

    zero_pad #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) PAD_STAGE (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(padded_pixel), .out_valid(padded_valid)
    );

    line_buffer #(.IMAGE_WIDTH(PADDED_WIDTH), .DATA_SIZE(DATA_SIZE)) LB (
        .clk(clk), .rst(rst),
        .pixel_in(padded_pixel),
        .buffer_out0(buffer_out0), .buffer_out1(buffer_out1),
        .buffer_out2(buffer_out2), .buffer_out3(buffer_out3)
    );

    sliding_window_gen #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .IMAGE_WIDTH(PADDED_WIDTH), .IMAGE_HEIGHT(PADDED_HEIGHT)) WG (
        .clk(clk), .rst(rst),
        .line_buffer0(buffer_out0), .line_buffer1(buffer_out1),
        .line_buffer2(buffer_out2), .line_buffer3(buffer_out3),
        .live_pixel(padded_pixel),
        .win00(win00), .win01(win01), .win02(win02), .win03(win03), .win04(win04),
        .win10(win10), .win11(win11), .win12(win12), .win13(win13), .win14(win14),
        .win20(win20), .win21(win21), .win22(win22), .win23(win23), .win24(win24),
        .win30(win30), .win31(win31), .win32(win32), .win33(win33), .win34(win34),
        .win40(win40), .win41(win41), .win42(win42), .win43(win43), .win44(win44),
        .window_valid(window_valid)
    );

    conv_block #(.DATA_SIZE(DATA_SIZE)) CONV (
        .clk(clk), .rst(rst),
        .window_valid(window_valid),
        .win00(win00), .win01(win01), .win02(win02), .win03(win03), .win04(win04),
        .win10(win10), .win11(win11), .win12(win12), .win13(win13), .win14(win14),
        .win20(win20), .win21(win21), .win22(win22), .win23(win23), .win24(win24),
        .win30(win30), .win31(win31), .win32(win32), .win33(win33), .win34(win34),
        .win40(win40), .win41(win41), .win42(win42), .win43(win43), .win44(win44),
        .sum_out(sum_out)
    );

    always @(posedge clk) begin
        if (rst) begin
            window_valid_d1 <= 0;
        end else begin
            window_valid_d1 <= window_valid;
        end
    end

    relu #(.DATA_SIZE(ACC_WIDTH)) ACT (
        .clk(clk), .rst(rst),
        .in_valid(window_valid_d1), .in(sum_out),
        .out(relu_out), .out_valid(relu_valid)
    );

    max_pool #(.DATA_SIZE(ACC_WIDTH), .IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT)) POOL (
        .clk(clk), .rst(rst),
        .in_valid(relu_valid), .in_pixel(relu_out),
        .out_pixel(out_pixel), .out_valid(out_valid)
    );
endmodule
