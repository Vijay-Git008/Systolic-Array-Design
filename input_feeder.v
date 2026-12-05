`timescale 1ns / 1ps
//==============================================================================
// MODULE 03 : INPUT FEEDER
//------------------------------------------------------------------------------
// 1. Accepts input matrices A and B (72-bit packed buses).
// 2. Generates the horizontal (A rows) and vertical (B columns) streams.
// 3. Introduces the skewing delays:
//        A row i  / B column i  start after i clock cycles.
// 4. Generates a valid signal that travels with the data, and is used as
//    the 'enable' of the systolic array.
//
// Packing (row-major, element [0][0] in the LSBs):
//        A_in[(3*r + c)*8 +: 8] = A[r][c]
//        B_in[(3*r + c)*8 +: 8] = B[r][c]
//   e.g. A_in = {A22,A21,A20, A12,A11,A10, A02,A01,A00}
//
// Skew schedule (step t = 0,1,2,...):
//        A_i(t) = A[i][t-i]   when 0 <= t-i <= 2, else 0
//        B_j(t) = B[t-j][j]   when 0 <= t-j <= 2, else 0
//
//   step :  0    1    2    3    4    5    6
//   A0   : A00  A01  A02   0    0    0    0
//   A1   :  0   A10  A11  A12   0    0    0
//   A2   :  0    0   A20  A21  A22   0    0
//   B0   : B00  B10  B20   0    0    0    0
//   B1   :  0   B01  B11  B21   0    0    0
//   B2   :  0    0   B02  B12  B22   0    0
//
// Outputs are registered, so the data and valid_out appear at the array
// one clock after the step is requested with feed_en.
//==============================================================================
module input_feeder (
    input                   clk,
    input                   reset,      // active-high synchronous reset
    input                   load_en,    // latch A_in / B_in into the feeder
    input                   feed_en,    // advance one skew step per clock

    input       [71:0]      A_in,
    input       [71:0]      B_in,

    output reg signed [7:0] A0, A1, A2, // to the left edge (rows 0..2)
    output reg signed [7:0] B0, B1, B2, // to the top edge  (cols 0..2)
    output reg              valid_out   // data on A*/B* is valid this cycle
);

    // Stored copies of the input matrices
    reg [71:0] A_mat;
    reg [71:0] B_mat;

    // Skew step counter
    reg [3:0]  step;

    //--------------------------------------------------------------------------
    // Element of row 'idx' of A at step t (skewed by idx cycles)
    //--------------------------------------------------------------------------
    function signed [7:0] a_stream;
        input [71:0] m;
        input [3:0]  t;
        input integer idx;
        integer k;
        begin
            k = t - idx;
            if (k >= 0 && k <= 2)
                a_stream = m[(3*idx + k)*8 +: 8];   // A[idx][k]
            else
                a_stream = 8'sd0;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Element of column 'idx' of B at step t (skewed by idx cycles)
    //--------------------------------------------------------------------------
    function signed [7:0] b_stream;
        input [71:0] m;
        input [3:0]  t;
        input integer idx;
        integer k;
        begin
            k = t - idx;
            if (k >= 0 && k <= 2)
                b_stream = m[(3*k + idx)*8 +: 8];   // B[k][idx]
            else
                b_stream = 8'sd0;
        end
    endfunction

    //--------------------------------------------------------------------------
    // Matrix load
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            A_mat <= 72'd0;
            B_mat <= 72'd0;
        end
        else if (load_en) begin
            A_mat <= A_in;
            B_mat <= B_in;
        end
    end

    //--------------------------------------------------------------------------
    // Skewed streaming + valid generation
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (reset || !feed_en) begin
            step      <= 4'd0;
            valid_out <= 1'b0;
            A0 <= 8'sd0;  A1 <= 8'sd0;  A2 <= 8'sd0;
            B0 <= 8'sd0;  B1 <= 8'sd0;  B2 <= 8'sd0;
        end
        else begin
            A0 <= a_stream(A_mat, step, 0);
            A1 <= a_stream(A_mat, step, 1);
            A2 <= a_stream(A_mat, step, 2);

            B0 <= b_stream(B_mat, step, 0);
            B1 <= b_stream(B_mat, step, 1);
            B2 <= b_stream(B_mat, step, 2);

            valid_out <= 1'b1;
            step      <= step + 4'd1;
        end
    end

endmodule
