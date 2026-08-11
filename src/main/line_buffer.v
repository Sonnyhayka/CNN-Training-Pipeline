`timescale 1ns / 1ps

module line_buffer
    #(parameter IMAGE_WIDTH = 10,
      parameter DATA_SIZE = 8,
      parameter NUM_LINES = 4)(

    input wire clk, rst,
    input wire in_valid,
    input wire [(DATA_SIZE-1):0] pixel_in,

    output wire [(NUM_LINES*DATA_SIZE-1):0] lines_bus
    );

    reg [(DATA_SIZE-1):0] line_mem [0:(NUM_LINES-1)] [0:(IMAGE_WIDTH-1)];
    reg [($clog2(IMAGE_WIDTH)-1):0] memory_index;
    integer i;

    genvar g;
    generate
        for (g = 0; g < NUM_LINES; g = g + 1) begin : gen_lines
            assign lines_bus[((g+1)*DATA_SIZE-1) -: DATA_SIZE] = line_mem[g][memory_index];
        end
    endgenerate

    always @(posedge clk) begin
        if (rst) begin
            memory_index <= 0;
        end else if (in_valid) begin
            if (memory_index == IMAGE_WIDTH-1) begin
                memory_index <= 0;
            end else begin
                memory_index <= memory_index + 1'b1;
            end
            line_mem[NUM_LINES-1][memory_index] <= pixel_in;
            for (i = 0; i < NUM_LINES-1; i = i + 1) begin
                line_mem[i][memory_index] <= line_mem[i+1][memory_index];
            end
        end
    end
endmodule
