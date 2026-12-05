`timescale 1ns / 1ps

module systolic_array_tb;

reg clk;
reg reset;
reg enable;

reg signed [7:0] A0, A1, A2;
reg signed [7:0] B0, B1, B2;

wire signed [19:0] C00, C01, C02;
wire signed [19:0] C10, C11, C12;
wire signed [19:0] C20, C21, C22;

// Instantiate Systolic Array

systolic_array uut (
    .clk(clk),
    .reset(reset),
    .enable(enable),

    .A0(A0), .A1(A1), .A2(A2),
    .B0(B0), .B1(B1), .B2(B2),

    .C00(C00), .C01(C01), .C02(C02),
    .C10(C10), .C11(C11), .C12(C12),
    .C20(C20), .C21(C21), .C22(C22)
);

// Clock generation

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// Test procedure


    
initial begin
    reset = 1;
    enable = 0;

    A0=0; A1=0; A2=0;
    B0=0; B1=0; B2=0;

    repeat(2) @(posedge clk);

    @(negedge clk);
    reset = 0;
    enable = 1;

    // Cycle 0
    A0=2; A1=0; A2=0;
    B0=1; B1=0; B2=0;

    // Cycle 1
    @(negedge clk);
    A0=3; A1=4; A2=0;
    B0=4; B1=2; B2=0;

    // Cycle 2
    @(negedge clk);
    A0=1; A1=5; A2=6;
    B0=3; B1=5; B2=1;

    // Cycle 3
    @(negedge clk);
    A0=0; A1=2; A2=7;
    B0=0; B1=6; B2=2;

    // Cycle 4
    @(negedge clk);
    A0=0; A1=0; A2=3;
    B0=0; B1=0; B2=7;

    // Cycle 5
    @(negedge clk);
    A0=0; A1=0; A2=0;
    B0=0; B1=0; B2=0;

    // Cycle 6
    @(negedge clk);

    @(posedge clk);
    #1;

    $display("----------------------------");
    $display("SECOND TEST RESULTS");
    $display("%d %d %d", C00, C01, C02);
    $display("%d %d %d", C10, C11, C12);
    $display("%d %d %d", C20, C21, C22);

    if (C00==17 && C01==25 && C02==15 &&
        C10==30 && C11==45 && C12==28 &&
        C20==43 && C21==65 && C22==41)
        $display("SECOND TEST PASSED!");
    else
        $display("SECOND TEST FAILED!");

    $finish;
end
endmodule
