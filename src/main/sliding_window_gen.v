`timescale 1ns / 1ps

module sliding_window_gen
    #(parameter WINDOW = 5,
      parameter DATA_SIZE = 8,
      parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10)(

    input wire clk, rst,
    input wire in_valid,
    input wire [((WINDOW-1)*DATA_SIZE-1):0] lines_bus,
    input wire [(DATA_SIZE-1):0] live_pixel,

    output wire [(WINDOW*WINDOW*DATA_SIZE-1):0] window_bus,
    output reg window_valid
    );

    localparam COL_WIDTH = $clog2(IMAGE_WIDTH);
    localparam ROW_WIDTH = $clog2(IMAGE_HEIGHT);
    localparam [(COL_WIDTH-1):0] LAST_COL = IMAGE_WIDTH-1;
    localparam [(ROW_WIDTH-1):0] LAST_ROW = IMAGE_HEIGHT-1;

    reg [(DATA_SIZE-1):0] win [0:(WINDOW-1)] [0:(WINDOW-1)];
    reg [(COL_WIDTH-1):0] column_counter;
    reg [(ROW_WIDTH-1):0] row_counter;
    integer i, j;

    genvar r, c;
    generate
        for (r = 0; r < WINDOW; r = r + 1) begin : gen_rows
            for (c = 0; c < WINDOW; c = c + 1) begin : gen_cols
                assign window_bus[((r*WINDOW+c+1)*DATA_SIZE-1) -: DATA_SIZE] = win[r][c];
            end
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            column_counter <= 0;
            row_counter <= 0;
            window_valid <= 0;
        end else if (in_valid) begin
            window_valid <= (row_counter >= WINDOW-1) && (column_counter >= WINDOW-1);
            if (column_counter == LAST_COL) begin
                column_counter <= 0;
                row_counter <= (row_counter == LAST_ROW) ? 0 : row_counter + 1;
            end else begin
                column_counter <= column_counter + 1;
            end
        end else begin
            window_valid <= 0;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < WINDOW; i = i + 1) begin
                for (j = 0; j < WINDOW; j = j + 1) begin
                    win[i][j] <= 0;
                end
            end
        end else if (in_valid) begin
            for (i = 0; i < WINDOW; i = i + 1) begin
                for (j = 0; j < WINDOW-1; j = j + 1) begin
                    win[i][j] <= win[i][j+1];
                end
            end
            for (i = 0; i < WINDOW-1; i = i + 1) begin
                win[i][WINDOW-1] <= lines_bus[((i+1)*DATA_SIZE-1) -: DATA_SIZE];
            end
            win[WINDOW-1][WINDOW-1] <= live_pixel;
        end
    end
endmodule
