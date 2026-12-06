`timescale 1ns / 1ps

//======================================================
// MODULE 06 : SYSTOLIC ARRAY TOP MODULE
//======================================================

module systolic_top (

    input clk,
    input reset,
    input start,

    input [71:0] A_in,
    input [71:0] B_in,

    output busy,
    output done,

    output [179:0] C_out

);

//======================================================
// INTERNAL CONTROL SIGNALS
//======================================================

wire load_en;
wire clear_acc;
wire feed_en;

wire valid_out;

wire [1:0] state;

wire array_reset;

//======================================================
// INPUT FEEDER OUTPUTS
//======================================================

wire signed [7:0] A0, A1, A2;
wire signed [7:0] B0, B1, B2;

//======================================================
// SYSTOLIC ARRAY OUTPUTS
//======================================================

wire signed [19:0] C00, C01, C02;
wire signed [19:0] C10, C11, C12;
wire signed [19:0] C20, C21, C22;

//======================================================
// ARRAY RESET GENERATION
//======================================================

assign array_reset = reset | clear_acc;

//======================================================
// MODULE 1 : CONTROL UNIT
//======================================================

control_unit #(
    .N(3)
)
control_inst (

    .clk(clk),
    .reset(reset),
    .start(start),

    .load_en(load_en),
    .clear_acc(clear_acc),
    .feed_en(feed_en),

    .busy(busy),
    .done(done),

    .state(state)

);

//======================================================
// MODULE 2 : INPUT FEEDER
//======================================================

input_feeder feeder_inst (

    .clk(clk),
    .reset(reset),

    .load_en(load_en),
    .feed_en(feed_en),

    .A_in(A_in),
    .B_in(B_in),

    .A0(A0),
    .A1(A1),
    .A2(A2),

    .B0(B0),
    .B1(B1),
    .B2(B2),

    .valid_out(valid_out)

);

//======================================================
// MODULE 3 : SYSTOLIC ARRAY
//======================================================

systolic_array array_inst (

    .clk(clk),
    .reset(array_reset),
    .enable(valid_out),

    .A0(A0),
    .A1(A1),
    .A2(A2),

    .B0(B0),
    .B1(B1),
    .B2(B2),

    .C00(C00),
    .C01(C01),
    .C02(C02),

    .C10(C10),
    .C11(C11),
    .C12(C12),

    .C20(C20),
    .C21(C21),
    .C22(C22)

);

//======================================================
// MODULE 4 : OUTPUT CAPTURE
//======================================================

output_capture capture_inst (

    .clk(clk),
    .reset(reset),
    .capture_enable(done),

    .C00(C00),
    .C01(C01),
    .C02(C02),

    .C10(C10),
    .C11(C11),
    .C12(C12),

    .C20(C20),
    .C21(C21),
    .C22(C22),

    .C_out(C_out)

);

endmodule
