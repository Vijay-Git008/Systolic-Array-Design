`timescale 1ns / 1ps

module tb_systolic_top;

//======================================================
// 1. SIGNAL DECLARATIONS
//======================================================

reg clk;
reg reset;
reg start;

reg [71:0] A_in;
reg [71:0] B_in;

wire busy;
wire done;

wire [179:0] C_out;


//======================================================
// 2. TOP MODULE INSTANTIATION
//======================================================

systolic_top dut (

    .clk(clk),
    .reset(reset),
    .start(start),

    .A_in(A_in),
    .B_in(B_in),

    .busy(busy),
    .done(done),

    .C_out(C_out)

);


//======================================================
// 3. CLOCK GENERATION
//======================================================

initial begin

    clk = 0;

    forever #5 clk = ~clk;

end


//======================================================
// 4. MAIN TEST PROCEDURE
//======================================================

initial begin

    // Initial values

    reset = 1;
    start = 0;

    A_in = 72'd0;
    B_in = 72'd0;


    // Hold reset for two clock cycles

    repeat(2) @(posedge clk);


    // Deassert reset and provide matrices

    @(negedge clk);

    reset = 0;


    // Matrix A = [1 2 3]
    //            [4 5 6]
    //            [7 8 9]

    A_in = {
        8'd9, 8'd8, 8'd7,
        8'd6, 8'd5, 8'd4,
        8'd3, 8'd2, 8'd1
    };


    // Matrix B = [1 2 3]
    //            [4 5 6]
    //            [7 8 9]

    B_in = {
        8'd9, 8'd8, 8'd7,
        8'd6, 8'd5, 8'd4,
        8'd3, 8'd2, 8'd1
    };


    // Give START pulse

    @(negedge clk);

    start = 1;

    @(negedge clk);

    start = 0;


    // Wait until computation completes

    wait(done == 1'b1);


    // Allow Output Capture to store results

    @(posedge clk);

    #1;


    // Display results

    $display("------------------------------------");
    $display("  3x3 SYSTOLIC ARRAY RESULTS");
    $display("------------------------------------");

    $display("%0d %0d %0d",
        $signed(C_out[179:160]),
        $signed(C_out[159:140]),
        $signed(C_out[139:120]));

    $display("%0d %0d %0d",
        $signed(C_out[119:100]),
        $signed(C_out[99:80]),
        $signed(C_out[79:60]));

    $display("%0d %0d %0d",
        $signed(C_out[59:40]),
        $signed(C_out[39:20]),
        $signed(C_out[19:0]));

    $display("------------------------------------");


    // Verify the results

    if (
        $signed(C_out[179:160]) == 20'sd30  &&
        $signed(C_out[159:140]) == 20'sd36  &&
        $signed(C_out[139:120]) == 20'sd42  &&

        $signed(C_out[119:100]) == 20'sd66  &&
        $signed(C_out[99:80])   == 20'sd81  &&
        $signed(C_out[79:60])   == 20'sd96  &&

        $signed(C_out[59:40])   == 20'sd102 &&
        $signed(C_out[39:20])   == 20'sd126 &&
        $signed(C_out[19:0])    == 20'sd150
    )

        $display("COMPLETE SYSTEM TEST PASSED!");

    else

        $display("COMPLETE SYSTEM TEST FAILED!");


    $display("------------------------------------");

    $finish;

end


//======================================================
// 5. SIMULATION TIMEOUT
//======================================================

initial begin

    #500;

    $display("ERROR: SIMULATION TIMEOUT!");

    $finish;

end

endmodule
