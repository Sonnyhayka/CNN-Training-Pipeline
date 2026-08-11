`timescale 1ns / 1ps

module max_pool
    #(parameter DATA_SIZE = 8,
      parameter NUM_CHANNELS = 1,
      parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10)(

    input wire clk, rst,
    input wire in_valid,
    input wire [(NUM_CHANNELS*DATA_SIZE-1):0] in_pixel,

    output reg [(NUM_CHANNELS*DATA_SIZE-1):0] out_pixel,
    output reg out_valid
    );

    localparam COL_WIDTH = $clog2(IMAGE_WIDTH);
    localparam ROW_WIDTH = $clog2(IMAGE_HEIGHT);
    localparam [(COL_WIDTH-1):0] LAST_COL = IMAGE_WIDTH-1;
    localparam [(ROW_WIDTH-1):0] LAST_ROW = IMAGE_HEIGHT-1;

    generate
        if ((IMAGE_WIDTH % 2) != 0 || (IMAGE_HEIGHT % 2) != 0) begin : gen_dim_check
            max_pool_requires_even_dimensions bad_parameter();
        end
    endgenerate

    reg [(COL_WIDTH-1):0] col_counter;
    reg [(ROW_WIDTH-1):0] row_counter;
    reg [(NUM_CHANNELS*DATA_SIZE-1):0] even_col_reg;
    reg [(NUM_CHANNELS*DATA_SIZE-1):0] row_buf [0:(IMAGE_WIDTH/2-1)];

    wire [(NUM_CHANNELS*DATA_SIZE-1):0] stored = row_buf[col_counter[(COL_WIDTH-1):1]];
    wire [(NUM_CHANNELS*DATA_SIZE-1):0] h_max;
    wire [(NUM_CHANNELS*DATA_SIZE-1):0] v_max;

    genvar g;
    generate
        for (g = 0; g < NUM_CHANNELS; g = g + 1) begin : gen_channels
            wire signed [(DATA_SIZE-1):0] even_ch = even_col_reg[(g*DATA_SIZE) +: DATA_SIZE];
            wire signed [(DATA_SIZE-1):0] in_ch = in_pixel[(g*DATA_SIZE) +: DATA_SIZE];
            wire signed [(DATA_SIZE-1):0] stored_ch = stored[(g*DATA_SIZE) +: DATA_SIZE];
            wire signed [(DATA_SIZE-1):0] h_ch = (even_ch > in_ch) ? even_ch : in_ch;
            assign h_max[(g*DATA_SIZE) +: DATA_SIZE] = h_ch;
            assign v_max[(g*DATA_SIZE) +: DATA_SIZE] = (stored_ch > h_ch) ? stored_ch : h_ch;
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            col_counter <= 0;
            row_counter <= 0;
            out_valid <= 0;
        end else if (in_valid) begin
            if (col_counter[0] == 1'b0) begin
                even_col_reg <= in_pixel;
                out_valid <= 0;
            end else if (row_counter[0] == 1'b0) begin
                row_buf[col_counter[(COL_WIDTH-1):1]] <= h_max;
                out_valid <= 0;
            end else begin
                out_pixel <= v_max;
                out_valid <= 1;
            end
            if (col_counter == LAST_COL) begin
                col_counter <= 0;
                row_counter <= (row_counter == LAST_ROW) ? 0 : row_counter + 1;
            end else begin
                col_counter <= col_counter + 1;
            end
        end else begin
            out_valid <= 0;
        end
    end
endmodule
