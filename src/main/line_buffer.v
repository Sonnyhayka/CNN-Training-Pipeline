`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06/22/2026 07:41:06 PM
// Design Name: 
// Module Name: line_buffer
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

// Assuming a 5x5 window generator

module line_buffer 
    #(parameter IMAGE_WIDTH = 10,
      parameter DATA_SIZE   = 24)(
    
    input wire clk, rst,
    input wire [(DATA_SIZE-1):0] pixel_in,
    
    output wire [(DATA_SIZE-1):0] buffer_out0,
    output wire [(DATA_SIZE-1):0] buffer_out1,
    output wire [(DATA_SIZE-1):0] buffer_out2,
    output wire [(DATA_SIZE-1):0] buffer_out3
    );
    
    // Internal registers to store a segment of the image
    // Each line_buffer represents one row of the input image
    reg [(DATA_SIZE-1):0] line_buffer0 [0:(IMAGE_WIDTH-1)];
    reg [(DATA_SIZE-1):0] line_buffer1 [0:(IMAGE_WIDTH-1)];
    reg [(DATA_SIZE-1):0] line_buffer2 [0:(IMAGE_WIDTH-1)];
    reg [(DATA_SIZE-1):0] line_buffer3 [0:(IMAGE_WIDTH-1)];
    reg [($clog2(IMAGE_WIDTH)-1):0] memory_index, wr_ptr;
    
    assign buffer_out3 = line_buffer3[memory_index];
    assign buffer_out2 = line_buffer2[memory_index];
    assign buffer_out1 = line_buffer1[memory_index];
    assign buffer_out0 = line_buffer0[memory_index];
    
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memory_index <= 0;
            wr_ptr <= 0;
        end else begin
            if (memory_index == IMAGE_WIDTH-1) begin
                memory_index <= 0;
                wr_ptr <= 0;
            end else begin
                memory_index <= memory_index + 1'b1;
            end
            
            // Pixel data is inserted from right (LSB) to left (MSB)
            // When the row is done, it begins to shift up to the next row; i.e., 3 --> 2
            line_buffer3[memory_index] <= pixel_in;
            line_buffer2[memory_index] <= line_buffer3[memory_index];
            line_buffer1[memory_index] <= line_buffer2[memory_index];
            line_buffer0[memory_index] <= line_buffer1[memory_index];
        end
    end
endmodule