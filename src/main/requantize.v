`timescale 1ns / 1ps

module requantize
    #(parameter IN_WIDTH = 22,
      parameter OUT_WIDTH = 8,
      parameter SHIFT = 8)(

    input wire clk, rst,
    input wire in_valid,
    input wire signed [(IN_WIDTH-1):0] in,

    output reg [(OUT_WIDTH-1):0] out,
    output reg out_valid
    );

    localparam [IN_WIDTH:0] ROUND = (SHIFT > 0) ? (1 << (SHIFT-1)) : 0;
    localparam [IN_WIDTH:0] MAXOUT = {{(IN_WIDTH+1-OUT_WIDTH){1'b0}}, {OUT_WIDTH{1'b1}}};

    reg [IN_WIDTH:0] rounded;
    reg [IN_WIDTH:0] shifted;

    always @(*) begin
        if (in[IN_WIDTH-1]) begin
            rounded = 0;
        end else begin
            rounded = {1'b0, in} + ROUND;
        end
        shifted = rounded >> SHIFT;
    end

    always @(posedge clk) begin
        if (rst) begin
            out <= 0;
            out_valid <= 0;
        end else begin
            if (shifted > MAXOUT) begin
                out <= {OUT_WIDTH{1'b1}};
            end else begin
                out <= shifted[(OUT_WIDTH-1):0];
            end
            out_valid <= in_valid;
        end
    end
endmodule
