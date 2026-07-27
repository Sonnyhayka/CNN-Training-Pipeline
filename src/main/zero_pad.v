`timescale 1ns / 1ps

module zero_pad
    #(parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10,
      parameter DATA_SIZE = 8,
      parameter WINDOW = 5)(

    input wire clk, rst,
    input wire [(DATA_SIZE-1):0] in_pixel,
    output wire in_ready,

    output wire [(DATA_SIZE-1):0] out_pixel
    );

    localparam PAD = (WINDOW-1)/2; // Border thickness
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD; // Width including padding
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD; // Height including padding
    localparam COL_WIDTH = $clog2(PADDED_WIDTH); 
    localparam ROW_WIDTH = $clog2(PADDED_HEIGHT);

    reg [(COL_WIDTH-1):0] pad_col; // Current column including padding
    reg [(ROW_WIDTH-1):0] pad_row; // Current row including padding

    wire is_border = (pad_row < PAD) || (pad_row >= IMAGE_HEIGHT+PAD)
                  || (pad_col < PAD) || (pad_col >= IMAGE_WIDTH+PAD);

    assign in_ready = ~is_border; // Input is ready when not in the border region
    assign out_pixel = is_border ? {DATA_SIZE{1'b0}} : in_pixel; // Output zero for border pixels, otherwise pass input

    always @(posedge clk) begin
        if (rst) begin
            pad_col <= 0;
            pad_row <= 0;
        end else begin
            if (pad_col == PADDED_WIDTH-1) begin
                pad_col <= 0;
                if (pad_row == PADDED_HEIGHT-1) begin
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
