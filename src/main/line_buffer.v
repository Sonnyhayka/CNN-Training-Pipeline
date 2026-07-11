`timescale 1ns / 1ps

module line_buffer 
    #(parameter IMAGE_WIDTH = 10,
      parameter DATA_SIZE = 24)(
    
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
    integer memory_index;
    
    assign buffer_out3 = line_buffer3[memory_index];
    assign buffer_out2 = line_buffer2[memory_index];
    assign buffer_out1 = line_buffer1[memory_index];
    assign buffer_out0 = line_buffer0[memory_index];
    
    // Always block to handle the line buffer operations
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            memory_index <= 0;
        end else begin
            if (memory_index == IMAGE_WIDTH-1) begin
                memory_index <= 0;
            end else begin
                memory_index <= memory_index + 1;
            end
            
            // Pixel data is inserted from right (LSB) to left (MSB)
            line_buffer3[memory_index] <= pixel_in;
            line_buffer2[memory_index] <= line_buffer3[memory_index];
            line_buffer1[memory_index] <= line_buffer2[memory_index];
            line_buffer0[memory_index] <= line_buffer1[memory_index];
        end
    end
endmodule
