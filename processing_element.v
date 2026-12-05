module processing_element(

    input clk,
    input reset,
    input enable,

    input signed [7:0] A_in,
    input signed [7:0] B_in,

    output reg signed [7:0] A_out,
    output reg signed [7:0] B_out,

    output reg signed [19:0] Acc

);

wire signed [15:0] product;

// Signed multiplication
assign product = A_in * B_in;

// Sequential operation
always @(posedge clk)
begin

    if (reset)
    begin
        A_out <= 0;
        B_out <= 0;
        Acc <= 0;
    end

    else
    begin

        // Forward operands
        A_out <= A_in;
        B_out <= B_in;

        // Multiply and accumulate
        if (enable)
        begin
            Acc <= Acc + {{4{product[15]}}, product};
        end

    end

end

endmodule