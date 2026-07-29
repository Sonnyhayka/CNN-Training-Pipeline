`timescale 1ns / 1ps

module conv_block #(parameter DATA_SIZE = 8)(
    input wire clk, rst, window_valid,
    input wire [(DATA_SIZE-1):0] win00, win01, win02, win03, win04,
    input wire [(DATA_SIZE-1):0] win10, win11, win12, win13, win14,
    input wire [(DATA_SIZE-1):0] win20, win21, win22, win23, win24,
    input wire [(DATA_SIZE-1):0] win30, win31, win32, win33, win34,
    input wire [(DATA_SIZE-1):0] win40, win41, win42, win43, win44,
    output reg [(2*DATA_SIZE+5):0] sum_out
    );
    
    integer i, j;
    reg [(2*DATA_SIZE+5):0] sum_total;
    reg [(DATA_SIZE - 1):0] kernel [0:4] [0:4];
    reg [(DATA_SIZE - 1):0] window [0:4] [0:4];
    
    // Purely combinational: window unpacking + full MAC sum
    always @(*) begin
        window[0][0] = win00; window[0][1] = win01; window[0][2] = win02; window[0][3] = win03; window[0][4] = win04;
        window[1][0] = win10; window[1][1] = win11; window[1][2] = win12; window[1][3] = win13; window[1][4] = win14;
        window[2][0] = win20; window[2][1] = win21; window[2][2] = win22; window[2][3] = win23; window[2][4] = win24;
        window[3][0] = win30; window[3][1] = win31; window[3][2] = win32; window[3][3] = win33; window[3][4] = win34;
        window[4][0] = win40; window[4][1] = win41; window[4][2] = win42; window[4][3] = win43; window[4][4] = win44;

        sum_total = 0;
        for (i=0;i<5;i=i+1) begin
            for (j=0;j<5;j=j+1) begin
                sum_total = sum_total + (kernel[i][j] * window[i][j]);
            end
        end
    end
    
    always @(posedge clk) begin
        if (rst) begin
            for (i=0;i<5;i=i+1) begin
                for (j=0;j<5;j=j+1) begin
                    kernel[i][j] <= 2;
                end
            end
            sum_out <= 0;
            
        end else begin
            if (window_valid == 1)
                sum_out <= sum_total;
            else
                sum_out <= 0;
        end
    end
endmodule