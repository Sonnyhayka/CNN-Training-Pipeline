`timescale 1ns / 1ps

module win_gen_tb();
    localparam IMAGE_WIDTH = 10,
               IMAGE_HEIGHT = 10,
               DATA_SIZE = 24,
               WINDOW = 5;

    integer i, r, c, error_count;
    reg clk, rst;
    reg [(DATA_SIZE-1):0] pixel_in;
    wire [(DATA_SIZE*(WINDOW-1)-1):0] line_taps_flat;
    wire [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat;
    wire window_valid;

    function [(DATA_SIZE-1):0] expected_pixel;
        input integer offset;
        reg signed [31:0] value;
        begin
            value = i - offset;
            expected_pixel = value[(DATA_SIZE-1):0];
        end
    endfunction

    function [(DATA_SIZE-1):0] window_pixel;
        input integer row, col;
        begin
            window_pixel = window_flat[(((row*WINDOW)+col+1)*DATA_SIZE-1) -: DATA_SIZE];
        end
    endfunction

    line_buffer #(.IMAGE_WIDTH(IMAGE_WIDTH), .DATA_SIZE(DATA_SIZE), .NUM_TAPS(WINDOW-1)) LB (
        .clk(clk), .rst(rst), .pixel_in(pixel_in),
        .buffer_out_flat(line_taps_flat)
    );
    sliding_window_gen #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE)) WG (
        .clk(clk), .rst(rst), .live_pixel(pixel_in),
        .line_taps_flat(line_taps_flat),
        .window_flat(window_flat),
        .window_valid(window_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        rst = 1;
        pixel_in = 0;
        error_count = 0;
        #10;
        rst = 0;

        for (i = 0; i < 500; i = i + 1) begin
            pixel_in = expected_pixel(0);
            @(posedge clk);
            #1;
            if (window_valid !== (((i / IMAGE_WIDTH) % IMAGE_HEIGHT >= WINDOW-1) && (i % IMAGE_WIDTH >= WINDOW-1))) begin
                error_count = error_count + 1;
            end
            if (window_valid) begin
                for (r = 0; r < WINDOW; r = r + 1) begin
                    for (c = 0; c < WINDOW; c = c + 1) begin
                        if (window_pixel(r, c) !== expected_pixel(((WINDOW-1-r)*IMAGE_WIDTH)+(WINDOW-1-c))) begin
                            error_count = error_count + 1;
                        end
                    end
                end
            end
            @(negedge clk);
        end
        if (error_count != 0) begin
            $fatal(1, "Window generator failed with %0d errors", error_count);
        end
        $finish;
    end
endmodule
