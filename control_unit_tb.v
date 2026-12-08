`timescale 1ns / 1ps
//==============================================================================
// Unit testbench : MODULE 04 - CONTROL UNIT (FSM)
//------------------------------------------------------------------------------
// Checks:
//   1. Reset puts the FSM in IDLE with every output low.
//   2. FSM stays in IDLE while start is low.
//   3. start -> LOAD for exactly 1 cycle (load_en, clear_acc, busy).
//   4. COMPUTE lasts exactly 3N-1 = 8 cycles (feed_en, busy).
//   5. DONE holds done = 1 (busy = 0) until the next start.
//   6. start from DONE begins a new run (repeated runs).
//   7. reset during COMPUTE returns the FSM to IDLE.
//==============================================================================
module control_unit_tb;

reg  clk;
reg  reset;
reg  start;

wire       load_en, clear_acc, feed_en, busy, done;
wire [1:0] state;

localparam [1:0] IDLE = 2'd0, LOAD = 2'd1, COMPUTE = 2'd2, DONE = 2'd3;

integer errors = 0;
integer i;

control_unit #(.N(3)) uut (
    .clk(clk), .reset(reset), .start(start),
    .load_en(load_en), .clear_acc(clear_acc), .feed_en(feed_en),
    .busy(busy), .done(done), .state(state)
);

initial begin
    clk = 0;
    forever #5 clk = ~clk;
end

// State name for the log
function [8*7:1] sname;
    input [1:0] s;
    case (s)
        IDLE    : sname = "IDLE";
        LOAD    : sname = "LOAD";
        COMPUTE : sname = "COMPUTE";
        DONE    : sname = "DONE";
    endcase
endfunction

// Check state and all five control outputs
task expect_state;
    input [8*24:1] label;
    input [1:0]    es;
    input          e_load, e_clear, e_feed, e_busy, e_done;
    begin
        $display("  %-7s load_en=%b clear_acc=%b feed_en=%b busy=%b done=%b",
                 sname(state), load_en, clear_acc, feed_en, busy, done);
        if (state !== es || load_en !== e_load || clear_acc !== e_clear ||
            feed_en !== e_feed || busy !== e_busy || done !== e_done) begin
            errors = errors + 1;
            $display("  FAIL %0s : expected %0s load=%b clear=%b feed=%b busy=%b done=%b",
                     label, sname(es), e_load, e_clear, e_feed, e_busy, e_done);
        end
    end
endtask

// One full start -> done run, checked cycle by cycle
task full_run;
    begin
        start = 1;
        @(negedge clk);
        start = 0;
        expect_state("LOAD", LOAD, 1, 1, 0, 1, 0);

        for (i = 0; i < 8; i = i + 1) begin
            @(negedge clk);
            expect_state("COMPUTE", COMPUTE, 0, 0, 1, 1, 0);
        end

        // DONE must hold while start stays low
        for (i = 0; i < 3; i = i + 1) begin
            @(negedge clk);
            expect_state("DONE (held)", DONE, 0, 0, 0, 0, 1);
        end
    end
endtask

initial begin
    reset = 1;
    start = 0;

    // 1. Reset
    $display("---- Test 1: reset");
    repeat (2) @(posedge clk);
    @(negedge clk);
    expect_state("reset", IDLE, 0, 0, 0, 0, 0);
    reset = 0;

    // 2. IDLE with start low
    $display("---- Test 2: IDLE waits for start");
    repeat (3) begin
        @(negedge clk);
        expect_state("IDLE", IDLE, 0, 0, 0, 0, 0);
    end

    // 3-5. Full run
    $display("---- Test 3: IDLE -> LOAD -> COMPUTE x8 -> DONE");
    full_run;

    // 6. Repeated run, started from DONE
    $display("---- Test 4: restart from DONE");
    full_run;

    // 7. Reset during COMPUTE
    $display("---- Test 5: reset during COMPUTE");
    start = 1;
    @(negedge clk);
    start = 0;
    repeat (4) @(negedge clk);
    expect_state("mid COMPUTE", COMPUTE, 0, 0, 1, 1, 0);
    reset = 1;
    @(negedge clk);
    reset = 0;
    expect_state("after reset", IDLE, 0, 0, 0, 0, 0);

    // And it can start cleanly again afterwards
    $display("---- Test 6: run after reset");
    full_run;

    $display("================================");
    if (errors == 0) $display("CONTROL UNIT: ALL TESTS PASSED!");
    else             $display("CONTROL UNIT: %0d ERRORS", errors);
    $display("================================");
    $finish;
end

endmodule
