`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/01/2026 12:12:42 PM
// Design Name: 
// Module Name: relu
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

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
            out_valid <= in_valid;
            if (in < 0) begin
                out <= 0;
            end else begin
                out <= in;
            end
        end
    end
endmodule
