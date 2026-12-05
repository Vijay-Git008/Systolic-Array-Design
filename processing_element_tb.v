`timescale 1ns / 1ps

module processing_element_tb;

reg clk;
reg reset;
reg enable;

reg signed [7:0] A_in;
reg signed [7:0] B_in;

wire signed [7:0] A_out;
wire signed [7:0] B_out;
wire signed [19:0] Acc;


// Instantiate Processing Element

processing_element DUT (

    .clk(clk),
    .reset(reset),
    .enable(enable),

    .A_in(A_in),
    .B_in(B_in),

    .A_out(A_out),
    .B_out(B_out),

    .Acc(Acc)

);


// Clock generation

always #5 clk = ~clk;


// Test sequence

initial
begin

    clk = 0;
    reset = 1;
    enable = 0;

    A_in = 0;
    B_in = 0;

    // Reset
    repeat(2) @(negedge clk);
    reset = 0;

    // Test 1: 3 x 4 = 12
    @(negedge clk);
    enable = 1;
    A_in = 3;
    B_in = 4;

    @(posedge clk);
    #1;
    $display("Test 1 Acc = %d", Acc);


    // Test 2: 2 x 5 = 10
    @(negedge clk);
    A_in = 2;
    B_in = 5;

    @(posedge clk);
    #1;
    $display("Test 2 Acc = %d", Acc);


    // Test 3: -2 x 3 = -6
    @(negedge clk);
    A_in = -2;
    B_in = 3;

    @(posedge clk);
    #1;
    $display("Test 3 Acc = %d", Acc);


    // Test 4: 4 x -2 = -8
    @(negedge clk);
    A_in = 4;
    B_in = -2;

    @(posedge clk);
    #1;
    $display("Test 4 Acc = %d", Acc);


    // Disable computation
    @(negedge clk);
    enable = 0;

    @(posedge clk);
    #1;
    $display("Final Acc = %d", Acc);

    #10;
    $finish;

end

endmodule