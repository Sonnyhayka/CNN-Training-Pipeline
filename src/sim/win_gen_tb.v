`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07/03/2026 11:50:38 AM
// Design Name: 
// Module Name: win_gen_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

module win_gen_tb();
    localparam IMAGE_WIDTH = 10,
               DATA_SIZE = 8,
               WINDOW = 5;
    
    integer i;
    wire window_valid;
    wire [(2*DATA_SIZE+5):0] sum_out;
    reg clk, rst;
    reg [(DATA_SIZE-1):0] pixel_in;
    wire [(DATA_SIZE-1):0] buffer_out0, buffer_out1,
                           buffer_out2, buffer_out3;
    wire [(DATA_SIZE-1):0] win00, win01, win02, win03, win04,
                           win10, win11, win12, win13, win14,
                           win20, win21, win22, win23, win24,
                           win30, win31, win32, win33, win34,
                           win40, win41, win42, win43, win44;
    
    line_buffer #(.IMAGE_WIDTH(10), .DATA_SIZE(8)) LB (
        .clk(clk), .rst(rst), .pixel_in(pixel_in),
        .buffer_out0(buffer_out0), .buffer_out1(buffer_out1),
        .buffer_out2(buffer_out2), .buffer_out3(buffer_out3)
    );

    sliding_window_gen #(.IMAGE_WIDTH(10), .WINDOW(5), .DATA_SIZE(8)) WG (
        .clk(clk), .rst(rst), .live_pixel(pixel_in),
        .line_buffer0(buffer_out0), .line_buffer1(buffer_out1),
        .line_buffer2(buffer_out2), .line_buffer3(buffer_out3),
        .win00(win00), .win01(win01), .win02(win02), .win03(win03), .win04(win04),
        .win10(win10), .win11(win11), .win12(win12), .win13(win13), .win14(win14),
        .win20(win20), .win21(win21), .win22(win22), .win23(win23), .win24(win24),
        .win30(win30), .win31(win31), .win32(win32), .win33(win33), .win34(win34),
        .win40(win40), .win41(win41), .win42(win42), .win43(win43), .win44(win44),
        .window_valid(window_valid)
    );
    
    conv_block #(.DATA_SIZE(8)) conv (.clk(clk), .rst(rst), .window_valid(window_valid),
        .win00(win00), .win01(win01), .win02(win02), .win03(win03), .win04(win04),
        .win10(win10), .win11(win11), .win12(win12), .win13(win13), .win14(win14),
        .win20(win20), .win21(win21), .win22(win22), .win23(win23), .win24(win24),
        .win30(win30), .win31(win31), .win32(win32), .win33(win33), .win34(win34),
        .win40(win40), .win41(win41), .win42(win42), .win43(win43), .win44(win44),
        .sum_out(sum_out)
    );
    
    initial clk = 0;
    always #5 clk = ~clk;
    
    initial begin
        rst <= 1; #10;
        rst <= 0;
        
        for (i = 0; i < 500; i = i + 1) begin
            @(posedge clk);
            pixel_in <= i;
        end
        
        #50;
        $finish;
    end
endmodule
