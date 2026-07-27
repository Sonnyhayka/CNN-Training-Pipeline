`timescale 1ns / 1ps

module cnn_pipeline_tb();
    localparam IMAGE_WIDTH = 6;
    localparam IMAGE_HEIGHT = 6;
    localparam DATA_SIZE = 8;
    localparam WINDOW = 3;
    localparam KDATA = 8;
    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam TAPS = WINDOW*WINDOW;
    localparam PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam ACC_WIDTH = DATA_SIZE + KDATA + $clog2(TAPS);
    localparam MAX_CYCLES = 2*PADDED_WIDTH*PADDED_HEIGHT;

    integer i, r, c, kr, kc, cycle, image_index, capture_index, error_count;
    reg clk, rst;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    reg kernel_load;
    reg [(KDATA*TAPS-1):0] kernel_flat;
    wire [(ACC_WIDTH-1):0] feature_pixel;
    wire feature_valid;

    reg signed [(DATA_SIZE-1):0] image [0:(PIXELS-1)];
    reg signed [(KDATA-1):0] kernel_val [0:(TAPS-1)];
    reg signed [(DATA_SIZE-1):0] padded [0:(PADDED_HEIGHT*PADDED_WIDTH-1)];
    reg signed [(ACC_WIDTH-1):0] reference [0:(PIXELS-1)];
    reg signed [(ACC_WIDTH-1):0] captured [0:(PIXELS-1)];
    reg signed [(ACC_WIDTH-1):0] acc;
    integer ref_index, pr, pc;

    cnn_pipeline #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW), .KDATA(KDATA)) DUT (
        .clk(clk), .rst(rst),
        .in_pixel(in_pixel), .in_ready(in_ready),
        .kernel_load(kernel_load), .kernel_flat(kernel_flat),
        .feature_pixel(feature_pixel), .feature_valid(feature_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst = 1;
        in_pixel = 0;
        kernel_load = 0;
        kernel_flat = 0;
        error_count = 0;
        image_index = 0;
        capture_index = 0;

        for (i = 0; i < PIXELS; i = i + 1) begin
            image[i] = i + 1;
        end
        kernel_val[0] = 1; kernel_val[1] = 2; kernel_val[2] = 1;
        kernel_val[3] = 0; kernel_val[4] = 0; kernel_val[5] = 0;
        kernel_val[6] = -1; kernel_val[7] = -2; kernel_val[8] = -1;
        for (i = 0; i < TAPS; i = i + 1) begin
            kernel_flat[((i+1)*KDATA-1) -: KDATA] = kernel_val[i];
        end

        for (pr = 0; pr < PADDED_HEIGHT; pr = pr + 1) begin
            for (pc = 0; pc < PADDED_WIDTH; pc = pc + 1) begin
                if (pr < PAD || pr >= IMAGE_HEIGHT+PAD || pc < PAD || pc >= IMAGE_WIDTH+PAD) begin
                    padded[pr*PADDED_WIDTH+pc] = 0;
                end else begin
                    padded[pr*PADDED_WIDTH+pc] = image[(pr-PAD)*IMAGE_WIDTH+(pc-PAD)];
                end
            end
        end

        ref_index = 0;
        for (pr = WINDOW-1; pr < PADDED_HEIGHT; pr = pr + 1) begin
            for (pc = WINDOW-1; pc < PADDED_WIDTH; pc = pc + 1) begin
                acc = 0;
                for (kr = 0; kr < WINDOW; kr = kr + 1) begin
                    for (kc = 0; kc < WINDOW; kc = kc + 1) begin
                        acc = acc + padded[(pr-(WINDOW-1)+kr)*PADDED_WIDTH+(pc-(WINDOW-1)+kc)] * kernel_val[kr*WINDOW+kc];
                    end
                end
                reference[ref_index] = acc;
                ref_index = ref_index + 1;
            end
        end

        #10;
        rst = 0;

        kernel_load = 1;
        @(posedge clk);
        #1;
        kernel_load = 0;

        for (cycle = 0; cycle < MAX_CYCLES; cycle = cycle + 1) begin
            if (image_index < PIXELS) begin
                in_pixel = image[image_index];
            end else begin
                in_pixel = 0;
            end
            #1;
            if (in_ready && image_index < PIXELS) begin
                image_index = image_index + 1;
            end
            @(posedge clk);
            #1;
            if (feature_valid && capture_index < PIXELS) begin
                captured[capture_index] = feature_pixel;
                capture_index = capture_index + 1;
            end
        end

        if (capture_index != PIXELS) begin
            error_count = error_count + 1;
        end
        for (i = 0; i < PIXELS; i = i + 1) begin
            if (captured[i] !== reference[i]) begin
                error_count = error_count + 1;
            end
        end

        if (error_count != 0) begin
            $fatal(1, "cnn_pipeline failed with %0d errors", error_count);
        end
        $finish;
    end
endmodule
