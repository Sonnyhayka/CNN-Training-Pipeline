`timescale 1ns / 1ps

module conv_mac_tb();
    localparam WINDOW = 3;
    localparam DATA_SIZE = 8;
    localparam KDATA = 8;
    localparam TAPS = WINDOW*WINDOW;
    localparam ACC_WIDTH = DATA_SIZE + KDATA + $clog2(TAPS);

    integer k, t, error_count;
    reg clk, rst;
    reg kernel_load;
    reg [(KDATA*TAPS-1):0] kernel_flat;
    reg [(DATA_SIZE*TAPS-1):0] window_flat;
    reg window_valid;
    wire [(ACC_WIDTH-1):0] feature_pixel;
    wire feature_valid;

    reg signed [(DATA_SIZE-1):0] window_val [0:(TAPS-1)];
    reg signed [(KDATA-1):0] kernel_val [0:(TAPS-1)];
    reg signed [(ACC_WIDTH-1):0] expected;

    conv_mac #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .KDATA(KDATA)) DUT (
        .clk(clk), .rst(rst),
        .kernel_load(kernel_load), .kernel_flat(kernel_flat),
        .window_flat(window_flat), .window_valid(window_valid),
        .feature_pixel(feature_pixel), .feature_valid(feature_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task pack_kernel;
        begin
            for (k = 0; k < TAPS; k = k + 1) begin
                kernel_flat[((k+1)*KDATA-1) -: KDATA] = kernel_val[k];
            end
        end
    endtask

    task pack_window;
        begin
            for (k = 0; k < TAPS; k = k + 1) begin
                window_flat[((k+1)*DATA_SIZE-1) -: DATA_SIZE] = window_val[k];
            end
        end
    endtask

    task load_kernel;
        begin
            pack_kernel;
            kernel_load = 1;
            @(posedge clk);
            #1;
            kernel_load = 0;
        end
    endtask

    task run_vector;
        begin
            pack_window;
            expected = 0;
            for (t = 0; t < TAPS; t = t + 1) begin
                expected = expected + window_val[t] * kernel_val[t];
            end
            window_valid = 1;
            @(posedge clk);
            #1;
            window_valid = 0;
            if (feature_valid !== 1'b1) begin
                error_count = error_count + 1;
            end
            if ($signed(feature_pixel) !== expected) begin
                error_count = error_count + 1;
            end
            @(posedge clk);
            #1;
        end
    endtask

    initial begin
        rst = 1;
        kernel_load = 0;
        window_valid = 0;
        kernel_flat = 0;
        window_flat = 0;
        error_count = 0;
        for (k = 0; k < TAPS; k = k + 1) begin
            window_val[k] = 0;
            kernel_val[k] = 0;
        end
        #10;
        rst = 0;
        @(posedge clk);
        #1;

        kernel_val[0] = 0; kernel_val[1] = 0; kernel_val[2] = 0;
        kernel_val[3] = 0; kernel_val[4] = 1; kernel_val[5] = 0;
        kernel_val[6] = 0; kernel_val[7] = 0; kernel_val[8] = 0;
        load_kernel;
        window_val[0] = 10; window_val[1] = 20; window_val[2] = 30;
        window_val[3] = 40; window_val[4] = 55; window_val[5] = 60;
        window_val[6] = 70; window_val[7] = 80; window_val[8] = 90;
        run_vector;

        kernel_val[0] = 1; kernel_val[1] = 1; kernel_val[2] = 1;
        kernel_val[3] = 1; kernel_val[4] = 1; kernel_val[5] = 1;
        kernel_val[6] = 1; kernel_val[7] = 1; kernel_val[8] = 1;
        load_kernel;
        window_val[0] = 1; window_val[1] = 2; window_val[2] = 3;
        window_val[3] = 4; window_val[4] = 5; window_val[5] = 6;
        window_val[6] = 7; window_val[7] = 8; window_val[8] = 9;
        run_vector;

        kernel_val[0] = 2; kernel_val[1] = -3; kernel_val[2] = 1;
        kernel_val[3] = 0; kernel_val[4] = -5; kernel_val[5] = 4;
        kernel_val[6] = -1; kernel_val[7] = 2; kernel_val[8] = -2;
        load_kernel;
        window_val[0] = -1; window_val[1] = -2; window_val[2] = 3;
        window_val[3] = -4; window_val[4] = 5; window_val[5] = -6;
        window_val[6] = 7; window_val[7] = -8; window_val[8] = 9;
        run_vector;

        if (error_count != 0) begin
            $fatal(1, "conv_mac failed with %0d errors", error_count);
        end
        $finish;
    end
endmodule
