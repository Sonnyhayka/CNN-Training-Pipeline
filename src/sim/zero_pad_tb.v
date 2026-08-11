`timescale 1ns / 1ps

module zero_pad_tb;
    localparam IMAGE_WIDTH = 6;
    localparam IMAGE_HEIGHT = 5;
    localparam DATA_SIZE = 8;
    localparam WINDOW = 3;
    localparam PAD = (WINDOW-1)/2;
    localparam PADDED_WIDTH = IMAGE_WIDTH + 2*PAD;
    localparam PADDED_HEIGHT = IMAGE_HEIGHT + 2*PAD;
    localparam TOTAL_CELLS = PADDED_WIDTH*PADDED_HEIGHT;
    localparam STALL_START = 20;
    localparam STALL_LEN = 4;
    localparam MAX_CYCLES = 1000;

    reg clk, rst;
    reg in_valid;
    reg [(DATA_SIZE-1):0] in_pixel;
    wire in_ready;
    wire [(DATA_SIZE-1):0] out_pixel;
    wire out_valid;

    integer error_count;
    integer cycle;
    integer exp_row, exp_col;
    integer cells_checked;
    integer pixel_index;
    integer stall_cycles;
    reg exp_border;

    zero_pad #(.IMAGE_WIDTH(IMAGE_WIDTH), .IMAGE_HEIGHT(IMAGE_HEIGHT), .DATA_SIZE(DATA_SIZE), .WINDOW(WINDOW)) DUT (
        .clk(clk), .rst(rst),
        .in_valid(in_valid), .in_pixel(in_pixel), .in_ready(in_ready),
        .out_pixel(out_pixel), .out_valid(out_valid)
    );

    always begin
        clk = 1; #5;
        clk = 0; #5;
    end

    initial begin
        error_count = 0;
        cycle = 0;
        exp_row = 0;
        exp_col = 0;
        cells_checked = 0;
        pixel_index = 0;
        stall_cycles = 0;
        rst = 1;
        in_valid = 0;
        in_pixel = 0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;
        while (cells_checked < 2*TOTAL_CELLS && cycle < MAX_CYCLES) begin
            in_valid = !(cycle >= STALL_START && cycle < STALL_START+STALL_LEN);
            in_pixel = (pixel_index*13 + 7) % 256;
            #1;
            exp_border = (exp_row < PAD) || (exp_row >= IMAGE_HEIGHT+PAD)
                      || (exp_col < PAD) || (exp_col >= IMAGE_WIDTH+PAD);
            if (in_ready !== ~exp_border) begin
                $display("cycle %0d row %0d col %0d in_ready %b expected %b", cycle, exp_row, exp_col, in_ready, ~exp_border);
                error_count = error_count + 1;
            end
            if (exp_border) begin
                if (out_valid !== 1'b1 || out_pixel !== {DATA_SIZE{1'b0}}) begin
                    $display("cycle %0d row %0d col %0d border out_valid %b out_pixel %0d", cycle, exp_row, exp_col, out_valid, out_pixel);
                    error_count = error_count + 1;
                end
            end else if (in_valid) begin
                if (out_valid !== 1'b1 || out_pixel !== in_pixel) begin
                    $display("cycle %0d row %0d col %0d interior out_valid %b out_pixel %0d expected %0d", cycle, exp_row, exp_col, out_valid, out_pixel, in_pixel);
                    error_count = error_count + 1;
                end
            end else begin
                if (out_valid !== 1'b0) begin
                    $display("cycle %0d row %0d col %0d stalled but out_valid %b", cycle, exp_row, exp_col, out_valid);
                    error_count = error_count + 1;
                end
                stall_cycles = stall_cycles + 1;
            end
            if (exp_border || in_valid) begin
                cells_checked = cells_checked + 1;
                if (!exp_border) begin
                    pixel_index = pixel_index + 1;
                end
                if (exp_col == PADDED_WIDTH-1) begin
                    exp_col = 0;
                    exp_row = (exp_row == PADDED_HEIGHT-1) ? 0 : exp_row + 1;
                end else begin
                    exp_col = exp_col + 1;
                end
            end
            cycle = cycle + 1;
            @(negedge clk);
        end
        if (cells_checked < 2*TOTAL_CELLS) begin
            $fatal(1, "zero_pad_tb timed out after %0d cycles with %0d cells checked", cycle, cells_checked);
        end
        if (stall_cycles == 0) begin
            $fatal(1, "zero_pad_tb never exercised an interior stall");
        end
        if (error_count != 0) begin
            $fatal(1, "zero_pad_tb failed with %0d errors", error_count);
        end
        $display("zero_pad_tb passed %0d raster cells with %0d stall cycles", cells_checked, stall_cycles);
        $finish;
    end
endmodule
