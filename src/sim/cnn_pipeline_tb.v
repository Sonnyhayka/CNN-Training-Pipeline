`timescale 1ns / 1ps

module cnn_pipeline_tb;
    localparam IMAGE_WIDTH = 10;
    localparam IMAGE_HEIGHT = 10;
    localparam DATA_SIZE = 8;
    localparam WINDOW = 5;
    localparam PAD = (WINDOW-1)/2;
    localparam ACC_WIDTH = 2*DATA_SIZE+6;
    localparam FRAME_PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam TOTAL_OUTPUTS = (IMAGE_WIDTH/2)*(IMAGE_HEIGHT/2);
    localparam MAX_CYCLES = 2000;

    reg clk, rst;
    reg in_valid;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    wire signed [(ACC_WIDTH-1):0] out_pixel;
    wire out_valid;

    integer image [0:(FRAME_PIXELS-1)];
    integer conv_map [0:(FRAME_PIXELS-1)];
    reg signed [(ACC_WIDTH-1):0] expected [0:(TOTAL_OUTPUTS-1)];
    reg signed [(ACC_WIDTH-1):0] captured [0:(TOTAL_OUTPUTS-1)];
    integer cap_count;
    integer error_count;
    integer cycle;
    integer idx;
    integer r, c, kr, kc, pr, pc;
    integer sum, m;

    cnn_pipeline #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(out_pixel), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    always @(negedge clk) begin
        if (!rst && out_valid) begin
            if (cap_count < TOTAL_OUTPUTS) begin
                captured[cap_count] = out_pixel;
            end
            cap_count = cap_count + 1;
        end
    end

    initial begin
        error_count = 0;
        cap_count = 0;
        cycle = 0;
        idx = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        for (r = 0; r < FRAME_PIXELS; r = r + 1) begin
            image[r] = (r*7 + 3) % 256;
        end
        for (r = 0; r < IMAGE_HEIGHT; r = r + 1) begin
            for (c = 0; c < IMAGE_WIDTH; c = c + 1) begin
                sum = 0;
                for (kr = 0; kr < WINDOW; kr = kr + 1) begin
                    for (kc = 0; kc < WINDOW; kc = kc + 1) begin
                        if (r+kr-PAD >= 0 && r+kr-PAD < IMAGE_HEIGHT && c+kc-PAD >= 0 && c+kc-PAD < IMAGE_WIDTH) begin
                            sum = sum + 2*image[(r+kr-PAD)*IMAGE_WIDTH + (c+kc-PAD)];
                        end
                    end
                end
                if (sum < 0) sum = 0;
                conv_map[r*IMAGE_WIDTH + c] = sum;
            end
        end
        for (pr = 0; pr < IMAGE_HEIGHT/2; pr = pr + 1) begin
            for (pc = 0; pc < IMAGE_WIDTH/2; pc = pc + 1) begin
                m = conv_map[2*pr*IMAGE_WIDTH + 2*pc];
                if (conv_map[2*pr*IMAGE_WIDTH + 2*pc + 1] > m) m = conv_map[2*pr*IMAGE_WIDTH + 2*pc + 1];
                if (conv_map[(2*pr+1)*IMAGE_WIDTH + 2*pc] > m) m = conv_map[(2*pr+1)*IMAGE_WIDTH + 2*pc];
                if (conv_map[(2*pr+1)*IMAGE_WIDTH + 2*pc + 1] > m) m = conv_map[(2*pr+1)*IMAGE_WIDTH + 2*pc + 1];
                expected[pr*(IMAGE_WIDTH/2) + pc] = m;
            end
        end
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        while (cap_count < TOTAL_OUTPUTS && cycle < MAX_CYCLES) begin
            in_valid = 1;
            in_pixel = image[idx % FRAME_PIXELS];
            #1;
            if (in_ready) begin
                idx = idx + 1;
            end
            @(negedge clk);
            cycle = cycle + 1;
        end
        if (cap_count < TOTAL_OUTPUTS) begin
            $fatal(1, "cnn_pipeline_tb timed out after %0d cycles with %0d outputs", cycle, cap_count);
        end
        for (r = 0; r < TOTAL_OUTPUTS; r = r + 1) begin
            if (captured[r] !== expected[r]) begin
                $display("output %0d got %0d expected %0d", r, captured[r], expected[r]);
                error_count = error_count + 1;
            end
        end
        if (error_count != 0) begin
            $fatal(1, "cnn_pipeline_tb failed with %0d errors", error_count);
        end
        $display("cnn_pipeline_tb passed %0d outputs against golden model", cap_count);
        $finish;
    end
endmodule
