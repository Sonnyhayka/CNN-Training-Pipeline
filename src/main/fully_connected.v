`timescale 1ns / 1ps

module fully_connected
    #(parameter DATA_SIZE = 8,
      parameter WEIGHT_SIZE = 8,
      parameter BIAS_SIZE = 32,
      parameter NUM_CHANNELS = 1,
      parameter NUM_INPUTS = 25,
      parameter NUM_CLASSES = 10,
      parameter WEIGHT_FILE = "src/main/fc_weights.mem",
      parameter BIAS_FILE = "src/main/fc_biases.mem")(

    input wire clk, rst,
    input wire in_valid,
    input wire [(NUM_CHANNELS*DATA_SIZE-1):0] in_pixel,

    output reg [(NUM_CLASSES*(DATA_SIZE+WEIGHT_SIZE+$clog2(NUM_INPUTS*NUM_CHANNELS))-1):0] out_scores,
    output reg out_valid
    );

    localparam ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(NUM_INPUTS*NUM_CHANNELS);
    localparam INDEX_WIDTH = $clog2(NUM_INPUTS);
    localparam [(INDEX_WIDTH-1):0] LAST_INDEX = NUM_INPUTS-1;

    reg signed [(WEIGHT_SIZE-1):0] weights [0:(NUM_CLASSES*NUM_INPUTS*NUM_CHANNELS-1)];
    reg signed [(BIAS_SIZE-1):0] biases [0:(NUM_CLASSES-1)];
    reg signed [(ACC_WIDTH-1):0] acc [0:(NUM_CLASSES-1)];
    reg signed [(ACC_WIDTH-1):0] mac [0:(NUM_CLASSES-1)];
    reg [(INDEX_WIDTH-1):0] index;
    integer k, ch;

    initial begin
        $readmemh(WEIGHT_FILE, weights);
        $readmemh(BIAS_FILE, biases);
    end

    always @(*) begin
        for (k = 0; k < NUM_CLASSES; k = k + 1) begin
            mac[k] = acc[k];
            for (ch = 0; ch < NUM_CHANNELS; ch = ch + 1) begin
                mac[k] = mac[k] + $signed(in_pixel[(ch*DATA_SIZE) +: DATA_SIZE]) * weights[(k*NUM_INPUTS+index)*NUM_CHANNELS+ch];
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            index <= 0;
            out_valid <= 0;
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                acc[k] <= 0;
            end
        end else begin
            out_valid <= 0;
            if (in_valid) begin
                if (index == LAST_INDEX) begin
                    for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                        out_scores[(k*ACC_WIDTH) +: ACC_WIDTH] <= mac[k] + biases[k];
                        acc[k] <= 0;
                    end
                    out_valid <= 1;
                    index <= 0;
                end else begin
                    for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                        acc[k] <= mac[k];
                    end
                    index <= index + 1;
                end
            end
        end
    end
endmodule
