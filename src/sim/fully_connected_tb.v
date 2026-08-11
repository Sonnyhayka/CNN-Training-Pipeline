`timescale 1ns / 1ps

module fully_connected_tb;
    localparam DATA_SIZE = 8;
    localparam WEIGHT_SIZE = 8;
    localparam BIAS_SIZE = 32;
    localparam NUM_CHANNELS = 2;
    localparam NUM_INPUTS = 25;
    localparam NUM_CLASSES = 10;
    localparam ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(NUM_INPUTS*NUM_CHANNELS);
    localparam NUM_IMAGES = 3;
    localparam MAX_CYCLES = 1000;

    reg clk, rst;
    reg in_valid;
    reg [(NUM_CHANNELS*DATA_SIZE-1):0] in_pixel;
    wire [(NUM_CLASSES*ACC_WIDTH-1):0] out_scores;
    wire out_valid;

    reg signed [(WEIGHT_SIZE-1):0] weights_tb [0:(NUM_CLASSES*NUM_INPUTS*NUM_CHANNELS-1)];
    reg signed [(BIAS_SIZE-1):0] biases_tb [0:(NUM_CLASSES-1)];
    integer pixels [0:(NUM_IMAGES*NUM_INPUTS*NUM_CHANNELS-1)];
    integer expected [0:(NUM_IMAGES*NUM_CLASSES-1)];
    integer captured [0:(NUM_IMAGES*NUM_CLASSES-1)];
    integer cap_count;
    integer error_count;
    integer cycle;
    integer n, img, k, j, ch, sum;

    fully_connected #(.DATA_SIZE(DATA_SIZE), .WEIGHT_SIZE(WEIGHT_SIZE), .BIAS_SIZE(BIAS_SIZE), .NUM_CHANNELS(NUM_CHANNELS), .NUM_INPUTS(NUM_INPUTS), .NUM_CLASSES(NUM_CLASSES)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel),
        .out_scores(out_scores), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    always @(negedge clk) begin
        if (!rst && out_valid) begin
            if (cap_count < NUM_IMAGES) begin
                for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                    captured[cap_count*NUM_CLASSES + k] = $signed(out_scores[(k*ACC_WIDTH) +: ACC_WIDTH]);
                end
            end
            cap_count = cap_count + 1;
        end
    end

    initial begin
        $readmemh("src/main/fc_weights.mem", weights_tb);
        $readmemh("src/main/fc_biases.mem", biases_tb);
        error_count = 0;
        cap_count = 0;
        cycle = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        for (n = 0; n < NUM_IMAGES*NUM_INPUTS*NUM_CHANNELS; n = n + 1) begin
            pixels[n] = ((n*37 + 11) % 200) - 100;
        end
        for (img = 0; img < NUM_IMAGES; img = img + 1) begin
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                sum = biases_tb[k];
                for (j = 0; j < NUM_INPUTS; j = j + 1) begin
                    for (ch = 0; ch < NUM_CHANNELS; ch = ch + 1) begin
                        sum = sum + pixels[(img*NUM_INPUTS + j)*NUM_CHANNELS + ch] * weights_tb[(k*NUM_INPUTS + j)*NUM_CHANNELS + ch];
                    end
                end
                expected[img*NUM_CLASSES + k] = sum;
            end
        end
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        n = 0;
        while (n < NUM_IMAGES*NUM_INPUTS && cycle < MAX_CYCLES) begin
            if (cycle % 6 == 5) begin
                in_valid = 0;
            end else begin
                in_valid = 1;
                for (ch = 0; ch < NUM_CHANNELS; ch = ch + 1) begin
                    in_pixel[(ch*DATA_SIZE) +: DATA_SIZE] = pixels[n*NUM_CHANNELS + ch];
                end
                n = n + 1;
            end
            @(negedge clk);
            cycle = cycle + 1;
        end
        in_valid = 0;
        @(negedge clk);
        @(negedge clk);
        @(negedge clk);
        if (cap_count != NUM_IMAGES) begin
            $fatal(1, "fully_connected_tb expected %0d out_valid pulses got %0d", NUM_IMAGES, cap_count);
        end
        for (img = 0; img < NUM_IMAGES; img = img + 1) begin
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                if (captured[img*NUM_CLASSES + k] != expected[img*NUM_CLASSES + k]) begin
                    $display("image %0d class %0d got %0d expected %0d", img, k, captured[img*NUM_CLASSES + k], expected[img*NUM_CLASSES + k]);
                    error_count = error_count + 1;
                end
            end
        end
        if (error_count != 0) begin
            $fatal(1, "fully_connected_tb failed with %0d errors", error_count);
        end
        $display("fully_connected_tb passed %0d images against golden model", NUM_IMAGES);
        $finish;
    end
endmodule
