`timescale 1ns / 1ps

module cnn_pipeline
    #(parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10,
      parameter DATA_SIZE = 8,
      parameter WEIGHT_SIZE = 8,
      parameter BIAS_SIZE = 32,
      parameter WINDOW = 5,
      parameter NUM_FILTERS = 1,
      parameter NUM_CLASSES = 10,
      parameter KERNEL_FILE = "src/main/conv_kernel.mem",
      parameter FC_WEIGHT_FILE = "src/main/fc_weights.mem",
      parameter FC_BIAS_FILE = "src/main/fc_biases.mem")(

    input wire clk, rst,
    input wire in_valid,
    input wire [(DATA_SIZE-1):0] in_pixel,
    output wire in_ready,

    output wire [(NUM_CLASSES*(DATA_SIZE+2*WEIGHT_SIZE+$clog2(WINDOW*WINDOW)+$clog2((IMAGE_WIDTH/2)*(IMAGE_HEIGHT/2)*NUM_FILTERS))-1):0] out_scores,
    output wire out_valid
    );

    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam CONV_ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(WINDOW*WINDOW);
    localparam POOLED_WIDTH = IMAGE_WIDTH/2;
    localparam POOLED_HEIGHT = IMAGE_HEIGHT/2;
    localparam NUM_INPUTS = POOLED_WIDTH*POOLED_HEIGHT;
    localparam FC_ACC_WIDTH = CONV_ACC_WIDTH + WEIGHT_SIZE + $clog2(NUM_INPUTS*NUM_FILTERS);

    wire [(DATA_SIZE-1):0] padded_pixel;
    wire padded_valid;
    wire [((WINDOW-1)*DATA_SIZE-1):0] lines_bus;
    wire [(WINDOW*WINDOW*DATA_SIZE-1):0] window_bus;
    wire window_valid;
    wire [(NUM_FILTERS*CONV_ACC_WIDTH-1):0] sum_out;
    reg window_valid_d1;
    wire [(NUM_FILTERS*CONV_ACC_WIDTH-1):0] relu_out;
    wire relu_valid;
    wire [(NUM_FILTERS*CONV_ACC_WIDTH-1):0] pool_out;
    wire pool_valid;

    zero_pad #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) PAD_STAGE (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(padded_pixel), .out_valid(padded_valid)
    );

    line_buffer #(.IMAGE_WIDTH(PADDED_WIDTH), .DATA_SIZE(DATA_SIZE), .NUM_LINES(WINDOW-1)) LB (
        .clk(clk), .rst(rst),
        .in_valid(padded_valid), .pixel_in(padded_pixel),
        .lines_bus(lines_bus)
    );

    sliding_window_gen #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .IMAGE_WIDTH(PADDED_WIDTH), .IMAGE_HEIGHT(PADDED_HEIGHT)) WG (
        .clk(clk), .rst(rst),
        .in_valid(padded_valid),
        .lines_bus(lines_bus),
        .live_pixel(padded_pixel),
        .window_bus(window_bus),
        .window_valid(window_valid)
    );

    conv_block #(.DATA_SIZE(DATA_SIZE), .WEIGHT_SIZE(WEIGHT_SIZE), .WINDOW(WINDOW), .NUM_FILTERS(NUM_FILTERS), .KERNEL_FILE(KERNEL_FILE)) CONV (
        .clk(clk), .rst(rst),
        .window_valid(window_valid),
        .window_bus(window_bus),
        .sum_out(sum_out)
    );

    always @(posedge clk) begin
        if (rst) begin
            window_valid_d1 <= 0;
        end else begin
            window_valid_d1 <= window_valid;
        end
    end

    relu #(.DATA_SIZE(CONV_ACC_WIDTH), .NUM_CHANNELS(NUM_FILTERS)) ACT (
        .clk(clk), .rst(rst),
        .in_valid(window_valid_d1), .in(sum_out),
        .out(relu_out), .out_valid(relu_valid)
    );

    max_pool #(.DATA_SIZE(CONV_ACC_WIDTH), .NUM_CHANNELS(NUM_FILTERS), .IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT)) POOL (
        .clk(clk), .rst(rst),
        .in_valid(relu_valid), .in_pixel(relu_out),
        .out_pixel(pool_out), .out_valid(pool_valid)
    );

    fully_connected #(.DATA_SIZE(CONV_ACC_WIDTH), .WEIGHT_SIZE(WEIGHT_SIZE), .BIAS_SIZE(BIAS_SIZE), .NUM_CHANNELS(NUM_FILTERS), .NUM_INPUTS(NUM_INPUTS), .NUM_CLASSES(NUM_CLASSES), .WEIGHT_FILE(FC_WEIGHT_FILE), .BIAS_FILE(FC_BIAS_FILE)) FC (
        .clk(clk), .rst(rst),
        .in_valid(pool_valid), .in_pixel(pool_out),
        .out_scores(out_scores), .out_valid(out_valid)
    );
endmodule
