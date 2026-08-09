`timescale 1ns / 1ps

module zero_pad
    #(parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10,
      parameter DATA_SIZE = 8,
      parameter WINDOW = 5)(

    input wire clk, rst,
    input wire in_valid,
    input wire [(DATA_SIZE-1):0] in_pixel,
    output wire in_ready,

    output wire [(DATA_SIZE-1):0] out_pixel,
    output wire out_valid
    );

    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam COL_WIDTH = $clog2(PADDED_WIDTH);
    localparam ROW_WIDTH = $clog2(PADDED_HEIGHT);
    localparam [(COL_WIDTH-1):0] LAST_COL = PADDED_WIDTH-1;
    localparam [(ROW_WIDTH-1):0] LAST_ROW = PADDED_HEIGHT-1;

    generate
        if ((WINDOW % 2) == 0) begin : gen_window_check
            zero_pad_requires_odd_window bad_parameter();
        end
    endgenerate

    reg [(COL_WIDTH-1):0] pad_col;
    reg [(ROW_WIDTH-1):0] pad_row;

    wire is_border = (pad_row < PAD) || (pad_row >= IMAGE_HEIGHT+PAD)
                  || (pad_col < PAD) || (pad_col >= IMAGE_WIDTH+PAD);

    assign in_ready = ~is_border;
    assign out_valid = is_border || in_valid;
    assign out_pixel = is_border ? {DATA_SIZE{1'b0}} : in_pixel;

    always @(posedge clk) begin
        if (rst) begin
            pad_col <= 0;
            pad_row <= 0;
        end else if (out_valid) begin
            if (pad_col == LAST_COL) begin
                pad_col <= 0;
                if (pad_row == LAST_ROW) begin
                    pad_row <= 0;
                end else begin
                    pad_row <= pad_row + 1;
                end
            end else begin
                pad_col <= pad_col + 1;
            end
        end
    end
endmodule
