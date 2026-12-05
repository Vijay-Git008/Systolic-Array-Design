`timescale 1ns / 1ps
//==============================================================================
// MODULE 04 : CONTROL UNIT (FSM)
//------------------------------------------------------------------------------
// State progression:   IDLE --start--> LOAD --> COMPUTE --> DONE
//                       ^                                    |
//                       |                 (start again) -----+--> LOAD
//
//   IDLE    : wait for start
//   LOAD    : 1 cycle  - feeder latches A and B (load_en)
//                       - array accumulators cleared (clear_acc)
//   COMPUTE : COMPUTE_CYCLES cycles - feeder streams skewed data (feed_en)
//   DONE    : results ready, done = 1 and held until the next start
//
// Why COMPUTE_CYCLES = 3N - 1 (= 8 for N = 3):
//   * The last PE (PE22) gets its last operand pair 3N-2 = 7 steps after
//     the first one enters PE00 (2N-1 skewed input steps + 2 hops).
//   * The feeder outputs are registered, which adds 1 more cycle.
//
// Control signals: start, busy, done, clear_acc, load_en (+ feed_en)
//==============================================================================
module control_unit #(
    parameter N = 3
)(
    input            clk,
    input            reset,       // active-high synchronous reset
    input            start,       // begin a new multiplication

    output reg       load_en,     // to feeder : latch matrices
    output reg       clear_acc,   // to array  : clear accumulators
    output reg       feed_en,     // to feeder : stream skewed operands
    output reg       busy,        // computation in progress
    output reg       done,        // result matrix ready

    output reg [1:0] state        // exposed for debug / waveform
);

    localparam [1:0] IDLE    = 2'd0,
                     LOAD    = 2'd1,
                     COMPUTE = 2'd2,
                     DONE    = 2'd3;

    localparam integer COMPUTE_CYCLES = 3*N - 1;

    reg [1:0] next_state;
    reg [3:0] count;

    //--------------------------------------------------------------------------
    // State register + cycle counter
    //--------------------------------------------------------------------------
    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            count <= 4'd0;
        end
        else begin
            state <= next_state;

            if (state == COMPUTE)
                count <= count + 4'd1;
            else
                count <= 4'd0;
        end
    end

    //--------------------------------------------------------------------------
    // Next-state logic
    //--------------------------------------------------------------------------
    always @(*) begin
        next_state = state;
        case (state)
            IDLE    : if (start) next_state = LOAD;
            LOAD    :            next_state = COMPUTE;
            COMPUTE : if (count == COMPUTE_CYCLES - 1) next_state = DONE;
            DONE    : if (start) next_state = LOAD;
            default :            next_state = IDLE;
        endcase
    end

    //--------------------------------------------------------------------------
    // Output logic (Moore)
    //--------------------------------------------------------------------------
    always @(*) begin
        load_en   = 1'b0;
        clear_acc = 1'b0;
        feed_en   = 1'b0;
        busy      = 1'b0;
        done      = 1'b0;

        case (state)
            LOAD    : begin load_en = 1'b1; clear_acc = 1'b1; busy = 1'b1; end
            COMPUTE : begin feed_en = 1'b1;                   busy = 1'b1; end
            DONE    : begin done    = 1'b1;                                end
            default : ;
        endcase
    end

endmodule
