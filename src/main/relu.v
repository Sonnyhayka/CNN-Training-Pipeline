`timescale 1ns / 1ps

module relu
    #(parameter DATA_SIZE = 8,
      parameter NUM_CHANNELS = 1)(

    input wire clk, rst,
    input wire in_valid,
    input wire [(NUM_CHANNELS*DATA_SIZE-1):0] in,
    output reg [(NUM_CHANNELS*DATA_SIZE-1):0] out,
    output reg out_valid
    );

    integer ch;

    always @(posedge clk) begin
        if (rst) begin
            out <= 0;
            out_valid <= 0;
        end else begin
            out_valid <= in_valid;
            for (ch = 0; ch < NUM_CHANNELS; ch = ch + 1) begin
                if (in[(ch+1)*DATA_SIZE-1]) begin
                    out[(ch*DATA_SIZE) +: DATA_SIZE] <= 0;
                end else begin
                    out[(ch*DATA_SIZE) +: DATA_SIZE] <= in[(ch*DATA_SIZE) +: DATA_SIZE];
                end
            end
        end
    end
endmodule
