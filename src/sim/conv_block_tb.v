`timescale 1ns / 1ps

module conv_block_tb();
    localparam WINDOW = 5;
    localparam DATA_SIZE = 8;
    localparam KDATA = 8;
    localparam ACC_WIDTH = DATA_SIZE + 1 + KDATA + 5;
    localparam NCASE = 6;

    integer t, error_count;
    reg clk, rst, kernel_load, window_valid;
    reg [(KDATA*WINDOW*WINDOW-1):0] kernel_flat;
    reg [(DATA_SIZE*WINDOW*WINDOW-1):0] window_flat;
    wire signed [(ACC_WIDTH-1):0] sum_out;
    wire sum_valid;

    reg signed [(KDATA-1):0] kern [0:(WINDOW-1)][0:(WINDOW-1)];
    reg [(DATA_SIZE-1):0] pix [0:(WINDOW-1)][0:(WINDOW-1)];
    reg signed [(ACC_WIDTH-1):0] golden;

    conv_block #(.WINDOW(WINDOW), .DATA_SIZE(DATA_SIZE), .KDATA(KDATA)) DUT (
        .clk(clk), .rst(rst),
        .kernel_load(kernel_load), .kernel_flat(kernel_flat),
        .window_flat(window_flat), .window_valid(window_valid),
        .sum_out(sum_out), .sum_valid(sum_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task build_case;
        input integer idx;
        integer br, bc;
        begin
            for (br = 0; br < WINDOW; br = br + 1) begin
                for (bc = 0; bc < WINDOW; bc = bc + 1) begin
                    case (idx)
                        0: begin kern[br][bc] = 1; pix[br][bc] = (br*WINDOW)+bc; end
                        1: begin kern[br][bc] = -1; pix[br][bc] = (br*WINDOW)+bc; end
                        2: begin kern[br][bc] = bc - 2; pix[br][bc] = (10*br) + bc + 1; end
                        3: begin kern[br][bc] = -128; pix[br][bc] = 255; end
                        4: begin kern[br][bc] = 127; pix[br][bc] = 255; end
                        5: begin kern[br][bc] = 0; pix[br][bc] = 255; end
                        default: begin kern[br][bc] = 0; pix[br][bc] = 0; end
                    endcase
                end
            end
        end
    endtask

    task pack_and_expect;
        integer pr, pc;
        begin
            golden = 0;
            for (pr = 0; pr < WINDOW; pr = pr + 1) begin
                for (pc = 0; pc < WINDOW; pc = pc + 1) begin
                    kernel_flat[(((pr*WINDOW)+pc+1)*KDATA-1) -: KDATA] = kern[pr][pc];
                    window_flat[(((pr*WINDOW)+pc+1)*DATA_SIZE-1) -: DATA_SIZE] = pix[pr][pc];
                    golden = golden + ($signed({1'b0, pix[pr][pc]}) * $signed(kern[pr][pc]));
                end
            end
        end
    endtask

    initial begin
        rst = 1;
        kernel_load = 0;
        window_valid = 0;
        kernel_flat = 0;
        window_flat = 0;
        error_count = 0;
        @(negedge clk);
        @(negedge clk);
        rst = 0;

        for (t = 0; t < NCASE; t = t + 1) begin
            build_case(t);
            pack_and_expect;
            kernel_load = 1;
            @(negedge clk);
            kernel_load = 0;
            window_valid = 1;
            @(negedge clk);
            window_valid = 0;
            if (sum_out !== golden) begin
                error_count = error_count + 1;
                $display("conv_block case %0d: want %0d got %0d", t, golden, sum_out);
            end
            if (sum_valid !== 1'b1) begin
                error_count = error_count + 1;
                $display("conv_block case %0d: sum_valid low", t);
            end
            @(negedge clk);
            if (sum_valid !== 1'b0) begin
                error_count = error_count + 1;
                $display("conv_block case %0d: sum_valid stuck high", t);
            end
            if (sum_out !== golden) begin
                error_count = error_count + 1;
                $display("conv_block case %0d: sum_out not held while invalid", t);
            end
        end

        if (error_count != 0) begin
            $fatal(1, "conv_block failed with %0d errors", error_count);
        end
        $display("conv_block passed %0d cases", NCASE);
        $finish;
    end
endmodule
