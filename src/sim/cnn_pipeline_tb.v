`timescale 1ns / 1ps

module cnn_pipeline_tb();
    localparam IMAGE_WIDTH = 6;
    localparam IMAGE_HEIGHT = 5;
    localparam DATA_SIZE = 8;
    localparam WINDOW = 3;
    localparam KDATA = 8;
    localparam SHIFT = 3;
    localparam PAD = (WINDOW-1)/2;
    localparam FRAME = IMAGE_WIDTH*IMAGE_HEIGHT;
    localparam EXPECTED = 2*FRAME;

    integer k, error_count;
    integer in_index;
    reg clk, rst, kernel_load;
    reg [(DATA_SIZE-1):0] in_pixel;
    reg [(KDATA*WINDOW*WINDOW-1):0] kernel_flat;
    wire in_ready;
    wire [(DATA_SIZE-1):0] feature_pixel;
    wire feature_valid;

    reg [(DATA_SIZE-1):0] image [0:(FRAME-1)];
    reg signed [(KDATA-1):0] kern [0:(WINDOW-1)][0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] captured [0:127];
    integer out_count;

    cnn_pipeline #(
        .IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT),
        .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW), .KDATA(KDATA), .SHIFT(SHIFT)
    ) DUT (
        .clk(clk), .rst(rst),
        .in_pixel(in_pixel), .in_ready(in_ready),
        .kernel_load(kernel_load), .kernel_flat(kernel_flat),
        .feature_pixel(feature_pixel), .feature_valid(feature_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    function [(DATA_SIZE-1):0] golden_pixel;
        input integer row;
        input integer col;
        integer gr, gc, sr, sc;
        reg signed [31:0] acc;
        begin
            acc = 0;
            for (gr = 0; gr < WINDOW; gr = gr + 1) begin
                for (gc = 0; gc < WINDOW; gc = gc + 1) begin
                    sr = row + gr - PAD;
                    sc = col + gc - PAD;
                    if (sr >= 0 && sr < IMAGE_HEIGHT && sc >= 0 && sc < IMAGE_WIDTH) begin
                        acc = acc + ($signed({1'b0, image[(sr*IMAGE_WIDTH)+sc]}) * $signed(kern[gr][gc]));
                    end
                end
            end
            if (acc < 0) begin
                acc = 0;
            end
            acc = (acc + (1 << (SHIFT-1))) >>> SHIFT;
            if (acc > 255) begin
                acc = 255;
            end
            golden_pixel = acc[(DATA_SIZE-1):0];
        end
    endfunction

    task build_stimulus;
        integer br, bc;
        begin
            for (br = 0; br < FRAME; br = br + 1) begin
                image[br] = ((br*13) + ((br/IMAGE_WIDTH)*29) + 5) % 256;
            end
            kern[0][0] = -1; kern[0][1] = 0; kern[0][2] = 1;
            kern[1][0] = -2; kern[1][1] = 0; kern[1][2] = 2;
            kern[2][0] = -1; kern[2][1] = 0; kern[2][2] = 1;
            for (br = 0; br < WINDOW; br = br + 1) begin
                for (bc = 0; bc < WINDOW; bc = bc + 1) begin
                    kernel_flat[(((br*WINDOW)+bc+1)*KDATA-1) -: KDATA] = kern[br][bc];
                end
            end
        end
    endtask

    always @(negedge clk) begin
        if (rst) begin
            in_index = 0;
            in_pixel = 0;
        end else begin
            if (in_ready) begin
                in_pixel = image[in_index % FRAME];
                in_index = in_index + 1;
            end else begin
                in_pixel = 0;
            end
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            out_count <= 0;
        end else if (feature_valid) begin
            captured[out_count] <= feature_pixel;
            out_count <= out_count + 1;
        end
    end

    initial begin
        rst = 1;
        kernel_load = 0;
        kernel_flat = 0;
        error_count = 0;
        build_stimulus;

        @(posedge clk);
        @(posedge clk);
        #1;
        rst = 0;
        kernel_load = 1;
        @(posedge clk);
        #1;
        kernel_load = 0;

        repeat (120) @(posedge clk);
        #1;

        if (out_count !== EXPECTED) begin
            error_count = error_count + 1;
            $display("cnn_pipeline: want %0d valid outputs got %0d", EXPECTED, out_count);
        end

        if (in_index < 2*FRAME) begin
            error_count = error_count + 1;
            $display("cnn_pipeline: only %0d pixels accepted, want at least %0d", in_index, 2*FRAME);
        end

        for (k = 0; k < EXPECTED && k < out_count; k = k + 1) begin
            if (captured[k] !== golden_pixel((k % FRAME) / IMAGE_WIDTH, k % IMAGE_WIDTH)) begin
                error_count = error_count + 1;
                $display("cnn_pipeline: frame %0d pixel (%0d,%0d) want %0d got %0d",
                         k / FRAME, (k % FRAME) / IMAGE_WIDTH, k % IMAGE_WIDTH,
                         golden_pixel((k % FRAME) / IMAGE_WIDTH, k % IMAGE_WIDTH), captured[k]);
            end
        end

        if (error_count != 0) begin
            $fatal(1, "cnn_pipeline failed with %0d errors", error_count);
        end
        $display("cnn_pipeline passed %0d outputs across 2 frames without reset", EXPECTED);
        $finish;
    end
endmodule
