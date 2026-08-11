`timescale 1ns / 1ps

module cnn_mnist_tb;
    localparam IMAGE_WIDTH = 28;
    localparam IMAGE_HEIGHT = 28;
    localparam DATA_SIZE = 8;
    localparam WEIGHT_SIZE = 8;
    localparam BIAS_SIZE = 32;
    localparam WINDOW = 5;
    localparam NUM_FILTERS = 8;
    localparam NUM_CLASSES = 10;
    localparam CONV_ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(WINDOW*WINDOW);
    localparam NUM_INPUTS = (IMAGE_WIDTH/2)*(IMAGE_HEIGHT/2);
    localparam FC_ACC_WIDTH = CONV_ACC_WIDTH + WEIGHT_SIZE + $clog2(NUM_INPUTS*NUM_FILTERS);
    localparam FRAME_PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam NUM_IMAGES = 200;
    localparam MAX_CYCLES = 300000;

    reg clk, rst;
    reg in_valid;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    wire [(NUM_CLASSES*FC_ACC_WIDTH-1):0] out_scores;
    wire out_valid;

    reg [(DATA_SIZE-1):0] images [0:(NUM_IMAGES*FRAME_PIXELS-1)];
    reg [(FC_ACC_WIDTH-1):0] exp_scores [0:(NUM_IMAGES*NUM_CLASSES-1)];
    reg [(FC_ACC_WIDTH-1):0] captured [0:(NUM_IMAGES*NUM_CLASSES-1)];
    integer cap_count;
    integer error_count;
    integer cycle;
    integer idx;
    integer i, k;
    integer fd;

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
            if (cap_count < NUM_IMAGES) begin
                for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                    captured[cap_count*NUM_CLASSES + k] = out_scores[(k*FC_ACC_WIDTH) +: FC_ACC_WIDTH];
                end
            end
            cap_count = cap_count + 1;
        end
    end

    initial begin
        fd = $fopen("python/vectors/mnist_images.hex", "r");
        if (fd == 0) begin
            $display("cnn_mnist_tb skipped, no vector files found");
            $finish;
        end
        $fclose(fd);
        $readmemh("python/vectors/mnist_images.hex", images);
        $readmemh("python/vectors/mnist_scores.hex", exp_scores);
        error_count = 0;
        cap_count = 0;
        cycle = 0;
        idx = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        while (cap_count < NUM_IMAGES && cycle < MAX_CYCLES) begin
            in_valid = 1;
            in_pixel = images[idx % (NUM_IMAGES*FRAME_PIXELS)];
            #1;
            if (in_ready) begin
                idx = idx + 1;
            end
            @(negedge clk);
            cycle = cycle + 1;
        end
        if (cap_count < NUM_IMAGES) begin
            $fatal(1, "cnn_mnist_tb timed out after %0d cycles with %0d outputs", cycle, cap_count);
        end
        for (i = 0; i < NUM_IMAGES; i = i + 1) begin
            for (k = 0; k < NUM_CLASSES; k = k + 1) begin
                if (captured[i*NUM_CLASSES + k] !== exp_scores[i*NUM_CLASSES + k]) begin
                    $display("image %0d class %0d got %0d expected %0d", i, k, $signed(captured[i*NUM_CLASSES + k]), $signed(exp_scores[i*NUM_CLASSES + k]));
                    error_count = error_count + 1;
                end
            end
        end
        if (error_count != 0) begin
            $fatal(1, "cnn_mnist_tb failed with %0d errors", error_count);
        end
        $display("cnn_mnist_tb passed %0d MNIST images bit exact against the trained model", NUM_IMAGES);
        $finish;
    end
endmodule
