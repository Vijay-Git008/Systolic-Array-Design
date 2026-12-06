`timescale 1ns / 1ps

//======================================================
// MODULE 05 : OUTPUT CAPTURE
//======================================================

module output_capture (

    input clk,
    input reset,
    input capture_enable,

    input signed [19:0] C00, C01, C02,
    input signed [19:0] C10, C11, C12,
    input signed [19:0] C20, C21, C22,

    output reg [179:0] C_out

);

// Capture final matrix results

always @(posedge clk)
begin

    if (reset)
    begin
        C_out <= 180'd0;
    end

    else if (capture_enable)
    begin
        C_out <= {
            C00, C01, C02,
            C10, C11, C12,
            C20, C21, C22
        };
    end

end

endmodule
