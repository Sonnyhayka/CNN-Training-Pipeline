`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/01/2026 12:31:37 PM
// Design Name: 
// Module Name: relu_tb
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

module relu_tb();
    logic clk, rst;
    logic signed [7:0] in;
    logic [7:0] out, expectedOut;
    logic [16:0] vectorList [7:0];
    integer i = 0;
    
    relu #(.DATA_SIZE(8)) dut(
        .clk(clk), .rst(rst),
        .in(in), .out(out)
    );

    always begin
        clk <= 1; #5;
        clk <= 0; #5;
    end
  
    initial begin
        $readmemb("inputVector.txt", vectorList);
    end
    
    always @(posedge clk) begin
        {rst, in, expectedOut} = vectorList[i];
    end
    
    always @(negedge clk) begin
        if (expectedOut !== out) begin
            $display("ReLU Fail for %b, %b != %b", in, expectedOut, out);
        end else begin
            $display("ReLU Pass for %b, %b = %b", in, expectedOut, out);
        end
        
        if (i == 8) begin
            $finish;
        end else begin
            i = i + 1;
        end
    end
endmodule
