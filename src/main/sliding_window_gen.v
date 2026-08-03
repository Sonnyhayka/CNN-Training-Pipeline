`timescale 1ns / 1ps

module sliding_window_gen
    #(parameter WINDOW = 5,
      parameter DATA_SIZE = 8,
      parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10)(

    input wire clk, rst,
    input wire [(DATA_SIZE*(WINDOW-1)-1):0] line_taps_flat,
    input wire [(DATA_SIZE-1):0] live_pixel,

    output wire [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat,
    output reg window_valid
    );

    localparam COL_WIDTH = $clog2(IMAGE_WIDTH);
    localparam ROW_WIDTH = $clog2(IMAGE_HEIGHT);

    reg [(DATA_SIZE-1):0] win_row [0:(WINDOW-1)][0:(WINDOW-1)];
    reg [(COL_WIDTH-1):0] column_counter;
    reg [(ROW_WIDTH-1):0] row_counter;
    integer r, c;

    wire [(DATA_SIZE-1):0] tap_pixel [0:(WINDOW-1)];

    generate
        genvar g;
        for (g = 0; g < WINDOW-1; g = g + 1) begin : gen_tap_pixel
            assign tap_pixel[g] = line_taps_flat[((g+1)*DATA_SIZE-1):(g*DATA_SIZE)];
        end
    endgenerate
    assign tap_pixel[WINDOW-1] = live_pixel;
    
    // Map the 2D window array to the flat output wire
    generate
        genvar gr, gc;
        for (gr = 0; gr < WINDOW; gr = gr + 1) begin : gen_window_row
            for (gc = 0; gc < WINDOW; gc = gc + 1) begin : gen_window_col
                assign window_flat[(((gr*WINDOW)+gc+1)*DATA_SIZE-1):(((gr*WINDOW)+gc)*DATA_SIZE)] = win_row[gr][gc];
            end
        end
    endgenerate

    // Update the window contents on each clock cycle
    always @(posedge clk) begin
        if (rst) begin
            column_counter <= 0;
            row_counter <= 0;
            window_valid <= 0;
        end else begin
            if (column_counter == IMAGE_WIDTH-1) begin
                column_counter <= 0;
                if (row_counter == IMAGE_HEIGHT-1) begin
                    row_counter <= 0;
                end else begin
                    row_counter <= row_counter + 1;
                end
            end else begin
                column_counter <= column_counter + 1;
            end
            window_valid <= (row_counter >= WINDOW-1) && (column_counter >= WINDOW-1);
        end
    end
    
    // Shift the window contents for each row on each clock cycle
    always @(posedge clk) begin
        if (rst) begin
            for (r = 0; r < WINDOW; r = r + 1) begin
                for (c = 0; c < WINDOW; c = c + 1) begin
                    win_row[r][c] <= 0;
                end
            end
        end else begin
            for (r = 0; r < WINDOW; r = r + 1) begin
                for (c = 0; c < WINDOW-1; c = c + 1) begin
                    win_row[r][c] <= win_row[r][c+1];
                end
                win_row[r][WINDOW-1] <= tap_pixel[r];
            end
        end
    end
endmodule
