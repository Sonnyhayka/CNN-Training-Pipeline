`timescale 1ns / 1ps

module cnn_pipeline_tb;
    localparam IMAGE_WIDTH = 10;
    localparam IMAGE_HEIGHT = 10;
    localparam DATA_SIZE = 8;
    localparam WEIGHT_SIZE = 8;
    localparam BIAS_SIZE = 32;
    localparam WINDOW = 5;
    localparam NUM_FILTERS = 2;
    localparam NUM_CLASSES = 10;
    localparam PAD = (WINDOW-1)/2;
    localparam CONV_ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(WINDOW*WINDOW);
    localparam POOLED_WIDTH = IMAGE_WIDTH/2;
    localparam POOLED_HEIGHT = IMAGE_HEIGHT/2;
    localparam NUM_INPUTS = POOLED_WIDTH*POOLED_HEIGHT;
    localparam FC_ACC_WIDTH = CONV_ACC_WIDTH + WEIGHT_SIZE + $clog2(NUM_INPUTS*NUM_FILTERS);
    localparam FRAME_PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam NUM_FRAMES = 2;
    localparam MAX_CYCLES = 3000;

    reg clk, rst;
    reg in_valid;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    wire [(NUM_CLASSES*FC_ACC_WIDTH-1):0] out_scores;
    wire out_valid;

    reg signed [(WEIGHT_SIZE-1):0] kernel_tb [0:(NUM_FILTERS*WINDOW*WINDOW-1)];
    reg signed [(WEIGHT_SIZE-1):0] fc_weights_tb [0:(NUM_CLASSES*NUM_INPUTS*NUM_FILTERS-1)];
    reg signed [(BIAS_SIZE-1):0] fc_biases_tb [0:(NUM_CLASSES-1)];
    integer image [0:(NUM_FRAMES*FRAME_PIXELS-1)];
    integer conv_map [0:(NUM_FILTERS*FRAME_PIXELS-1)];
    integer pooled [0:(NUM_FILTERS*NUM_INPUTS-1)];
    integer expected [0:(NUM_FRAMES*NUM_CLASSES-1)];
    integer captured [0:(NUM_FRAMES*NUM_CLASSES-1)];
    integer cap_count;
    integer error_count;
    integer cycle;
    integer idx;
    integer f, ff, r, c, kr, kc, pr, pc, k, j;
    integer sum, m;

    cnn_pipeline #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WEIGHT_SIZE(WEIGHT_SIZE), .BIAS_SIZE(BIAS_SIZE), .WINDOW(WINDOW), .NUM_FILTERS(NUM_FILTERS), .NUM_CLASSES(NUM_CLASSES)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel), .in_ready(in_ready),
        .out_scores(out_scores), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    always @(negedge clk) begin
        if (!rst && out_valid) begin
            if (cap_count < NUM_FRAMES) begin
                for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                    captured[cap_count*NUM_CLASSES + k] = $signed(out_scores[(k*FC_ACC_WIDTH) +: FC_ACC_WIDTH]);
                end
            end
            cap_count = cap_count + 1;
        end
    end

    initial begin
        $readmemh("src/main/conv_kernel.mem", kernel_tb);
        $readmemh("src/main/fc_weights.mem", fc_weights_tb);
        $readmemh("src/main/fc_biases.mem", fc_biases_tb);
        error_count = 0;
        cap_count = 0;
        cycle = 0;
        idx = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        for (r = 0; r < FRAME_PIXELS; r = r + 1) begin
            image[r] = (r*7 + 3) % 256;
            image[FRAME_PIXELS + r] = (r*11 + 5) % 256;
        end
        for (f = 0; f < NUM_FRAMES; f = f + 1) begin
            for (ff = 0; ff < NUM_FILTERS; ff = ff + 1) begin
                for (r = 0; r < IMAGE_HEIGHT; r = r + 1) begin
                    for (c = 0; c < IMAGE_WIDTH; c = c + 1) begin
                        sum = 0;
                        for (kr = 0; kr < WINDOW; kr = kr + 1) begin
                            for (kc = 0; kc < WINDOW; kc = kc + 1) begin
                                if (r+kr-PAD >= 0 && r+kr-PAD < IMAGE_HEIGHT && c+kc-PAD >= 0 && c+kc-PAD < IMAGE_WIDTH) begin
                                    sum = sum + kernel_tb[ff*WINDOW*WINDOW + kr*WINDOW + kc] * image[f*FRAME_PIXELS + (r+kr-PAD)*IMAGE_WIDTH + (c+kc-PAD)];
                                end
                            end
                        end
                        if (sum < 0) sum = 0;
                        conv_map[ff*FRAME_PIXELS + r*IMAGE_WIDTH + c] = sum;
                    end
                end
                for (pr = 0; pr < POOLED_HEIGHT; pr = pr + 1) begin
                    for (pc = 0; pc < POOLED_WIDTH; pc = pc + 1) begin
                        m = conv_map[ff*FRAME_PIXELS + 2*pr*IMAGE_WIDTH + 2*pc];
                        if (conv_map[ff*FRAME_PIXELS + 2*pr*IMAGE_WIDTH + 2*pc + 1] > m) m = conv_map[ff*FRAME_PIXELS + 2*pr*IMAGE_WIDTH + 2*pc + 1];
                        if (conv_map[ff*FRAME_PIXELS + (2*pr+1)*IMAGE_WIDTH + 2*pc] > m) m = conv_map[ff*FRAME_PIXELS + (2*pr+1)*IMAGE_WIDTH + 2*pc];
                        if (conv_map[ff*FRAME_PIXELS + (2*pr+1)*IMAGE_WIDTH + 2*pc + 1] > m) m = conv_map[ff*FRAME_PIXELS + (2*pr+1)*IMAGE_WIDTH + 2*pc + 1];
                        pooled[(pr*POOLED_WIDTH + pc)*NUM_FILTERS + ff] = m;
                    end
                end
            end
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                sum = fc_biases_tb[k];
                for (j = 0; j < NUM_INPUTS; j = j + 1) begin
                    for (ff = 0; ff < NUM_FILTERS; ff = ff + 1) begin
                        sum = sum + pooled[j*NUM_FILTERS + ff] * fc_weights_tb[(k*NUM_INPUTS + j)*NUM_FILTERS + ff];
                    end
                end
                expected[f*NUM_CLASSES + k] = sum;
            end
        end
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        while (cap_count < NUM_FRAMES && cycle < MAX_CYCLES) begin
            in_valid = 1;
            in_pixel = image[idx % (NUM_FRAMES*FRAME_PIXELS)];
            #1;
            if (in_ready) begin
                idx = idx + 1;
            end
            @(negedge clk);
            cycle = cycle + 1;
        end
        if (cap_count < NUM_FRAMES) begin
            $fatal(1, "cnn_pipeline_tb timed out after %0d cycles with %0d outputs", cycle, cap_count);
        end
        for (f = 0; f < NUM_FRAMES; f = f + 1) begin
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                if (captured[f*NUM_CLASSES + k] != expected[f*NUM_CLASSES + k]) begin
                    $display("frame %0d class %0d got %0d expected %0d", f, k, captured[f*NUM_CLASSES + k], expected[f*NUM_CLASSES + k]);
                    error_count = error_count + 1;
                end
            end
        end
        if (error_count != 0) begin
            $fatal(1, "cnn_pipeline_tb failed with %0d errors", error_count);
        end
        $display("cnn_pipeline_tb passed %0d frames against golden model", NUM_FRAMES);
        $finish;
    end
endmodule
