`timescale 1ns / 1ps

module line_buffer
    #(parameter IMAGE_WIDTH = 10,
      parameter DATA_SIZE = 24,
      parameter NUM_TAPS = 4)(

    input wire clk, rst,
    input wire [(DATA_SIZE-1):0] pixel_in,
    output wire [(DATA_SIZE*NUM_TAPS-1):0] buffer_out_flat
    );

    localparam ADDR_WIDTH = $clog2(IMAGE_WIDTH);

    // Memory initialization for simulation (optional)
    reg [(DATA_SIZE-1):0] line_mem [0:(NUM_TAPS-1)][0:(IMAGE_WIDTH-1)];
    reg [(ADDR_WIDTH-1):0] memory_index;
    integer t;
    
    // Instead of using a single-dimensional array, 2D array to represent the line buffer for each tap and each column.
    generate
        genvar g;
        for (g = 0; g < NUM_TAPS; g = g + 1) begin : gen_buffer_out
            assign buffer_out_flat[((g+1)*DATA_SIZE-1):(g*DATA_SIZE)] = line_mem[g][memory_index];
        end
    endgenerate

    // Update memory index and shift line buffer contents
    always @(posedge clk) begin
        if (rst) begin
            memory_index <= 0;
        end else begin
            if (memory_index == IMAGE_WIDTH-1) begin
                memory_index <= 0;
            end else begin
                memory_index <= memory_index + 1;
            end

            // Shift the line buffer contents for the current memory index
            line_mem[NUM_TAPS-1][memory_index] <= pixel_in;
            for (t = 0; t < NUM_TAPS-1; t = t + 1) begin
                line_mem[t][memory_index] <= line_mem[t+1][memory_index];
            end
        end
    end
endmodule
