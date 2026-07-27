`timescale 1ns / 1ps

module conv_mac
    #(parameter WINDOW = 5,
      parameter DATA_SIZE = 8,
      parameter KDATA = 8)(

    input wire clk, rst,
    input wire kernel_load,
    input wire [(KDATA*WINDOW*WINDOW-1):0] kernel_flat,
    input wire [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat,
    input wire window_valid,

    output reg [(DATA_SIZE+KDATA+$clog2(WINDOW*WINDOW)-1):0] feature_pixel,
    output reg feature_valid
    );

    localparam TAPS = WINDOW*WINDOW;
    localparam ACC_WIDTH = DATA_SIZE + KDATA + $clog2(TAPS);

    reg signed [(KDATA-1):0] kernel_mem [0:(TAPS-1)];
    wire signed [(DATA_SIZE-1):0] window_pixel [0:(TAPS-1)];
    integer k;

    generate
        genvar g;
        for (g = 0; g < TAPS; g = g + 1) begin : gen_window_pixel
            assign window_pixel[g] = window_flat[((g+1)*DATA_SIZE-1) -: DATA_SIZE];
        end
    endgenerate

    reg signed [(ACC_WIDTH-1):0] accumulator;
    integer m;

    always @(*) begin
        accumulator = 0;
        for (m = 0; m < TAPS; m = m + 1) begin
            accumulator = accumulator + window_pixel[m] * kernel_mem[m];
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            for (k = 0; k < TAPS; k = k + 1) begin
                kernel_mem[k] <= 0;
            end
        end else if (kernel_load) begin
            for (k = 0; k < TAPS; k = k + 1) begin
                kernel_mem[k] <= kernel_flat[((k+1)*KDATA-1) -: KDATA];
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            feature_pixel <= 0;
            feature_valid <= 0;
        end else begin
            feature_pixel <= accumulator;
            feature_valid <= window_valid;
        end
    end
endmodule
