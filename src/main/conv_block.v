`timescale 1ns / 1ps

module conv_block
    #(parameter DATA_SIZE = 8,
      parameter WEIGHT_SIZE = 8,
      parameter WINDOW = 5,
      parameter NUM_FILTERS = 1,
      parameter KERNEL_FILE = "src/main/conv_kernel.mem")(

    input wire clk, rst, window_valid,
    input wire [(WINDOW*WINDOW*DATA_SIZE-1):0] window_bus,

    output reg [(NUM_FILTERS*(DATA_SIZE+WEIGHT_SIZE+$clog2(WINDOW*WINDOW))-1):0] sum_out
    );

    localparam ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(WINDOW*WINDOW);

    reg signed [(WEIGHT_SIZE-1):0] kernel [0:(NUM_FILTERS*WINDOW*WINDOW-1)];
    reg signed [(ACC_WIDTH-1):0] sum_total [0:(NUM_FILTERS-1)];
    integer f, k;

    initial begin
        $readmemh(KERNEL_FILE, kernel);
    end

    always @(*) begin
        for (f = 0; f < NUM_FILTERS; f = f + 1) begin
            sum_total[f] = 0;
            for (k = 0; k < WINDOW*WINDOW; k = k + 1) begin
                sum_total[f] = sum_total[f] + $signed({1'b0, window_bus[((k+1)*DATA_SIZE-1) -: DATA_SIZE]}) * kernel[f*WINDOW*WINDOW+k];
            end
        end
    end

    always @(posedge clk) begin
        for (f = 0; f < NUM_FILTERS; f = f + 1) begin
            if (rst) begin
                sum_out[(f*ACC_WIDTH) +: ACC_WIDTH] <= 0;
            end else begin
                if (window_valid == 1)
                    sum_out[(f*ACC_WIDTH) +: ACC_WIDTH] <= sum_total[f];
                else
                    sum_out[(f*ACC_WIDTH) +: ACC_WIDTH] <= 0;
            end
        end
    end
endmodule
