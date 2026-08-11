`timescale 1ns / 1ps

module win_gen_tb;
    localparam IMAGE_WIDTH = 10;
    localparam IMAGE_HEIGHT = 10;
    localparam DATA_SIZE = 8;
    localparam WEIGHT_SIZE = 8;
    localparam WINDOW = 5;
    localparam ACC_WIDTH = DATA_SIZE + WEIGHT_SIZE + $clog2(WINDOW*WINDOW);
    localparam FRAME_PIXELS = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam NUM_FRAMES = 2;
    localparam TOTAL_PIXELS = NUM_FRAMES*FRAME_PIXELS;

    reg clk, rst;
    reg in_valid;
    reg [(DATA_SIZE-1):0] pixel_in;
    wire [((WINDOW-1)*DATA_SIZE-1):0] lines_bus;
    wire [(WINDOW*WINDOW*DATA_SIZE-1):0] window_bus;
    wire window_valid;
    wire signed [(ACC_WIDTH-1):0] sum_out;

    reg signed [(WEIGHT_SIZE-1):0] kernel_tb [0:(WINDOW*WINDOW-1)];
    integer stream [0:(TOTAL_PIXELS-1)];
    integer error_count;
    integer n, i, j, cyc;
    integer h1, h2;
    integer pr, pc, sum;
    reg exp_wv;
    reg signed [(ACC_WIDTH-1):0] exp_sum;

    line_buffer #(.IMAGE_WIDTH(IMAGE_WIDTH), .DATA_SIZE(DATA_SIZE), .NUM_LINES(WINDOW-1)) LB (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .pixel_in(pixel_in),
        .lines_bus(lines_bus)
    );

    sliding_window_gen #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT)) WG (
        .clk(clk), .rst(rst),
        .in_valid(in_valid),
        .lines_bus(lines_bus),
        .live_pixel(pixel_in),
        .window_bus(window_bus),
        .window_valid(window_valid)
    );

    conv_block #(.DATA_SIZE(DATA_SIZE), .WEIGHT_SIZE(WEIGHT_SIZE), .WINDOW(WINDOW)) CONV (
        .clk(clk), .rst(rst),
        .window_valid(window_valid),
        .window_bus(window_bus),
        .sum_out(sum_out)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    initial begin
        $readmemh("src/main/conv_kernel.mem", kernel_tb);
        error_count = 0;
        rst = 1;
        in_valid = 0;
        pixel_in = 0;
        h1 = -1;
        h2 = -1;
        n = 0;
        cyc = 0;
        for (i = 0; i < TOTAL_PIXELS; i = i + 1) begin
            stream[i] = (i*5 + 1) % 256;
        end
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        while (n < TOTAL_PIXELS || h1 != -1 || h2 != -1) begin
            @(negedge clk);
            pr = (h1 % FRAME_PIXELS) / IMAGE_WIDTH;
            pc = h1 % IMAGE_WIDTH;
            exp_wv = (h1 >= 0) && (pr >= WINDOW-1) && (pc >= WINDOW-1);
            if (window_valid !== exp_wv) begin
                $display("cycle %0d pixel %0d window_valid got %b expected %b", cyc, h1, window_valid, exp_wv);
                error_count = error_count + 1;
            end
            if (exp_wv) begin
                for (i = 0; i < WINDOW; i = i + 1) begin
                    for (j = 0; j < WINDOW; j = j + 1) begin
                        if (window_bus[((i*WINDOW+j+1)*DATA_SIZE-1) -: DATA_SIZE] !== stream[h1 - IMAGE_WIDTH*(WINDOW-1-i) - (WINDOW-1-j)]) begin
                            $display("pixel %0d window[%0d][%0d] got %0d expected %0d", h1, i, j, window_bus[((i*WINDOW+j+1)*DATA_SIZE-1) -: DATA_SIZE], stream[h1 - IMAGE_WIDTH*(WINDOW-1-i) - (WINDOW-1-j)]);
                            error_count = error_count + 1;
                        end
                    end
                end
            end
            pr = (h2 % FRAME_PIXELS) / IMAGE_WIDTH;
            pc = h2 % IMAGE_WIDTH;
            if ((h2 >= 0) && (pr >= WINDOW-1) && (pc >= WINDOW-1)) begin
                sum = 0;
                for (i = 0; i < WINDOW; i = i + 1) begin
                    for (j = 0; j < WINDOW; j = j + 1) begin
                        sum = sum + kernel_tb[i*WINDOW+j] * stream[h2 - IMAGE_WIDTH*(WINDOW-1-i) - (WINDOW-1-j)];
                    end
                end
                exp_sum = sum;
            end else begin
                exp_sum = 0;
            end
            if (sum_out !== exp_sum) begin
                $display("pixel %0d sum_out got %0d expected %0d", h2, sum_out, exp_sum);
                error_count = error_count + 1;
            end
            h2 = h1;
            if (n < TOTAL_PIXELS && (cyc % 11 != 8)) begin
                in_valid = 1;
                pixel_in = stream[n];
                h1 = n;
                n = n + 1;
            end else begin
                in_valid = 0;
                h1 = -1;
            end
            cyc = cyc + 1;
        end
        if (error_count != 0) begin
            $fatal(1, "win_gen_tb failed with %0d errors", error_count);
        end
        $display("win_gen_tb passed %0d pixels against golden model", TOTAL_PIXELS);
        $finish;
    end
endmodule
