`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/20/2026 07:06:23 PM
// Design Name: Sliding Window Generator
// Module Name: sliding_window_gen
// Project Name: Convolutional Neural Network for Object Recognition
// Target Devices: Basys3
// Tool Versions: Vivado 2024.1
// Description: 
// 
// Dependencies: 
// 
// Revision: 
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module sliding_window_gen 
    #(parameter WINDOW = 5,
      parameter DATA_SIZE = 8,
      parameter IMAGE_WIDTH = 10,
      parameter IMAGE_HEIGHT = 10)(
    
    input wire clk, rst,
    input wire [(DATA_SIZE-1):0] line_buffer0,
    input wire [(DATA_SIZE-1):0] line_buffer1,
    input wire [(DATA_SIZE-1):0] line_buffer2,
    input wire [(DATA_SIZE-1):0] line_buffer3,
    input wire [(DATA_SIZE-1):0] live_pixel,
    
    // Output pixels for the 5x5 window
    output wire [(DATA_SIZE-1):0] win00, win01, win02, win03, win04,
    output wire [(DATA_SIZE-1):0] win10, win11, win12, win13, win14,
    output wire [(DATA_SIZE-1):0] win20, win21, win22, win23, win24,
    output wire [(DATA_SIZE-1):0] win30, win31, win32, win33, win34,
    output wire [(DATA_SIZE-1):0] win40, win41, win42, win43, win44,
    output reg window_valid
    );
    
    reg [(DATA_SIZE-1):0] win_row0 [0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] win_row1 [0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] win_row2 [0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] win_row3 [0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] win_row4 [0:(WINDOW-1)];
    localparam COL_WIDTH = $clog2(IMAGE_WIDTH);
    localparam ROW_WIDTH = $clog2(IMAGE_HEIGHT);
    localparam [(COL_WIDTH-1):0] LAST_COL = IMAGE_WIDTH-1;
    localparam [(ROW_WIDTH-1):0] LAST_ROW = IMAGE_HEIGHT-1;

    reg [(COL_WIDTH-1):0] column_counter;
    reg [(ROW_WIDTH-1):0] row_counter;
    integer i;
    
    assign win00 = win_row0[0];
    assign win01 = win_row0[1];
    assign win02 = win_row0[2];
    assign win03 = win_row0[3];
    assign win04 = win_row0[4];
    
    assign win10 = win_row1[0];
    assign win11 = win_row1[1];
    assign win12 = win_row1[2];
    assign win13 = win_row1[3];
    assign win14 = win_row1[4];
    
    assign win20 = win_row2[0];
    assign win21 = win_row2[1];
    assign win22 = win_row2[2];
    assign win23 = win_row2[3];
    assign win24 = win_row2[4];
    
    assign win30 = win_row3[0];
    assign win31 = win_row3[1];
    assign win32 = win_row3[2];
    assign win33 = win_row3[3];
    assign win34 = win_row3[4];
    
    assign win40 = win_row4[0];
    assign win41 = win_row4[1];
    assign win42 = win_row4[2];
    assign win43 = win_row4[3];
    assign win44 = win_row4[4];
    
    always @(posedge clk) begin
        if (rst) begin
            column_counter <= 0;
            row_counter <= 0;
            window_valid <= 0;
        end else begin
            window_valid <= (row_counter >= WINDOW-1) && (column_counter >= WINDOW-1);
            if (column_counter == LAST_COL) begin
                column_counter <= 0;
                row_counter <= (row_counter == LAST_ROW) ? 0 : row_counter + 1;
            end else begin
                column_counter <= column_counter + 1;
            end
        end
    end
    
    always @(posedge clk) begin        
        if (rst) begin
            for (i=0;i<WINDOW;i=i+1) begin
                win_row0[i] <= 0;
                win_row1[i] <= 0;
                win_row2[i] <= 0;
                win_row3[i] <= 0;
                win_row4[i] <= 0;
            end
        end else begin
            for (i=0;i<WINDOW-1;i=i+1) begin
                win_row0[i] <= win_row0[i+1];
                win_row1[i] <= win_row1[i+1];
                win_row2[i] <= win_row2[i+1];
                win_row3[i] <= win_row3[i+1];
                win_row4[i] <= win_row4[i+1];
            end
            win_row0[4] <= line_buffer0;
            win_row1[4] <= line_buffer1;
            win_row2[4] <= line_buffer2;
            win_row3[4] <= line_buffer3;
            win_row4[4] <= live_pixel;
        end
    end
endmodule