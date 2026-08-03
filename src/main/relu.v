`timescale 1ns / 1ps

module relu #(parameter DATA_SIZE = 8)(
    input wire clk, rst,
    input wire in_valid,
    input wire signed [DATA_SIZE-1:0] in,
    output reg signed [DATA_SIZE-1:0] out,
    output reg out_valid
    );

    always @(posedge clk) begin
        if (rst) begin
            out <= 0;
            out_valid <= 0;
        end else begin
            if (in[DATA_SIZE-1]) begin
                out <= 0;
            end else begin
                out <= in;
            end
            out_valid <= in_valid;
        end
    end
endmodule
