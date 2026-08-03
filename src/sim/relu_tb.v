`timescale 1ns / 1ps

module relu_tb();
    localparam NARROW = 8;
    localparam WIDE = 22;
    localparam NVEC = 20;

    integer v, error_count;
    reg clk;
    reg rst, n_valid;
    reg signed [(NARROW-1):0] n_in;
    wire signed [(NARROW-1):0] n_out;
    wire n_out_valid;

    reg w_rst, w_valid;
    reg signed [(WIDE-1):0] w_in;
    wire signed [(WIDE-1):0] w_out;
    wire w_out_valid;

    reg [(2*NARROW):0] vec [0:(NVEC-1)];
    reg vec_rst;
    reg signed [(NARROW-1):0] vec_in;
    reg signed [(NARROW-1):0] vec_out;

    relu #(.DATA_SIZE(NARROW)) NARROW_DUT (
        .clk(clk), .rst(rst),
        .in_valid(n_valid), .in(n_in),
        .out(n_out), .out_valid(n_out_valid)
    );

    relu #(.DATA_SIZE(WIDE)) WIDE_DUT (
        .clk(clk), .rst(w_rst),
        .in_valid(w_valid), .in(w_in),
        .out(w_out), .out_valid(w_out_valid)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task check_wide;
        input signed [(WIDE-1):0] value;
        input signed [(WIDE-1):0] want;
        begin
            w_in = value;
            @(posedge clk);
            #1;
            if (w_out !== want) begin
                error_count = error_count + 1;
                $display("relu wide: in=%0d want %0d got %0d", value, want, w_out);
            end
            if (w_out_valid !== 1'b1) begin
                error_count = error_count + 1;
                $display("relu wide: out_valid low for in=%0d", value);
            end
            @(negedge clk);
        end
    endtask

    initial begin
        rst = 1;
        w_rst = 1;
        n_valid = 1;
        w_valid = 0;
        n_in = 0;
        w_in = 0;
        error_count = 0;

        $readmemb("src/sim/inputVector.txt", vec);
        if (vec[NVEC-1] === {(2*NARROW+1){1'bx}}) begin
            $fatal(1, "relu_tb could not read src/sim/inputVector.txt");
        end

        @(negedge clk);
        for (v = 0; v < NVEC; v = v + 1) begin
            vec_rst = vec[v][2*NARROW];
            vec_in = vec[v][(2*NARROW-1) -: NARROW];
            vec_out = vec[v][(NARROW-1) -: NARROW];
            rst = vec_rst;
            n_in = vec_in;
            @(posedge clk);
            #1;
            if (n_out !== vec_out) begin
                error_count = error_count + 1;
                $display("relu vector %0d: rst=%b in=%0d want %0d got %0d", v, vec_rst, vec_in, vec_out, n_out);
            end
            @(negedge clk);
        end

        rst = 1;
        n_valid = 0;
        w_rst = 0;
        w_valid = 1;
        @(negedge clk);

        check_wide(0, 0);
        check_wide(1, 1);
        check_wide(-1, 0);
        check_wide(816000, 816000);
        check_wide(-816000, 0);
        check_wide(2097151, 2097151);
        check_wide(-2097152, 0);
        check_wide(-1048576, 0);
        check_wide(1048575, 1048575);

        w_valid = 0;
        w_in = 12345;
        @(posedge clk);
        #1;
        if (w_out_valid !== 1'b0) begin
            error_count = error_count + 1;
            $display("relu wide: out_valid stuck high with in_valid low");
        end
        if (w_out !== 12345) begin
            error_count = error_count + 1;
            $display("relu wide: data path gated by in_valid, want 12345 got %0d", w_out);
        end
        @(negedge clk);

        if (error_count != 0) begin
            $fatal(1, "relu failed with %0d errors", error_count);
        end
        $display("relu passed %0d file vectors and 9 wide cases", NVEC);
        $finish;
    end
endmodule
