module systolic_array(
    input clk,
    input reset,
    input enable,

    input signed [7:0] A0, A1, A2,
    input signed [7:0] B0, B1, B2,

    output signed [19:0] C00, C01, C02,
    output signed [19:0] C10, C11, C12,
    output signed [19:0] C20, C21, C22
);

// Internal A connections
wire signed [7:0] a01, a02;
wire signed [7:0] a11, a12;
wire signed [7:0] a21, a22;

// Internal B connections
wire signed [7:0] b10, b20;
wire signed [7:0] b11, b21;
wire signed [7:0] b12, b22;

// First row
processing_element PE00(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(A0), .B_in(B0),
    .A_out(a01), .B_out(b10), .Acc(C00)
);

processing_element PE01(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a01), .B_in(B1),
    .A_out(a02), .B_out(b11), .Acc(C01)
);

processing_element PE02(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a02), .B_in(B2),
    .A_out(), .B_out(b12), .Acc(C02)
);

// Second row
processing_element PE10(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(A1), .B_in(b10),
    .A_out(a11), .B_out(b20), .Acc(C10)
);

processing_element PE11(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a11), .B_in(b11),
    .A_out(a12), .B_out(b21), .Acc(C11)
);

processing_element PE12(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a12), .B_in(b12),
    .A_out(), .B_out(b22), .Acc(C12)
);

// Third row
processing_element PE20(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(A2), .B_in(b20),
    .A_out(a21), .B_out(), .Acc(C20)
);

processing_element PE21(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a21), .B_in(b21),
    .A_out(a22), .B_out(), .Acc(C21)
);

processing_element PE22(
    .clk(clk), .reset(reset), .enable(enable),
    .A_in(a22), .B_in(b22),
    .A_out(), .B_out(), .Acc(C22)
);

endmodule