`timescale 1ns / 1ps

module conv_block
    #(parameter WINDOW = 5,
      parameter DATA_SIZE = 8,
      parameter KDATA = 8)(

    input wire clk, rst,
    input wire kernel_load,
    input wire [(KDATA*WINDOW*WINDOW-1):0] kernel_flat,
    input wire [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat,
    input wire window_valid,

    output reg signed [(DATA_SIZE+KDATA+$clog2(WINDOW*WINDOW)):0] sum_out,
    output reg sum_valid
    );

    localparam ACC_WIDTH = DATA_SIZE + 1 + KDATA + $clog2(WINDOW*WINDOW);

    integer mi, mj;
    integer ki, kj;

    reg signed [(KDATA-1):0] kernel [0:(WINDOW-1)][0:(WINDOW-1)];
    reg signed [(ACC_WIDTH-1):0] sum_total;

    always @(*) begin
        sum_total = 0;
        for (mi = 0; mi < WINDOW; mi = mi + 1) begin
            for (mj = 0; mj < WINDOW; mj = mj + 1) begin
                sum_total = sum_total + ($signed({1'b0, window_flat[(((mi*WINDOW)+mj+1)*DATA_SIZE-1) -: DATA_SIZE]}) * $signed(kernel[mi][mj]));
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            for (ki = 0; ki < WINDOW; ki = ki + 1) begin
                for (kj = 0; kj < WINDOW; kj = kj + 1) begin
                    kernel[ki][kj] <= 0;
                end
            end
            sum_out <= 0;
            sum_valid <= 0;
        end else begin
            if (kernel_load) begin
                for (ki = 0; ki < WINDOW; ki = ki + 1) begin
                    for (kj = 0; kj < WINDOW; kj = kj + 1) begin
                        kernel[ki][kj] <= kernel_flat[(((ki*WINDOW)+kj+1)*KDATA-1) -: KDATA];
                    end
                end
            end
            if (window_valid) begin
                sum_out <= sum_total;
            end
            sum_valid <= window_valid;
        end
    end
endmodule
