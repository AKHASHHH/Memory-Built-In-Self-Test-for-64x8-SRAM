`timescale 1ns/1ps
// ============================================================
// Module: mbist_controller
// Description: 2-state FSM to control the MBIST process
//              States: RESET and TEST
//              - RESET: NbarT=0, ld=1. Moves to TEST when start=1
//              - TEST:  NbarT=1, ld=0. Moves to RESET when cout=1
// ============================================================

module mbist_controller (
    input  logic clk,
    input  logic rst,    // Resets FSM to RESET state
    input  logic start,  // Triggers BIST process (RESET -> TEST)
    input  logic cout,   // Signals test completion (TEST -> RESET)
    output logic NbarT,  // High during TEST phase
    output logic ld      // High during RESET phase (loads mbist_counter)
);

    // ---- State encoding ----
    typedef enum logic {
        RESET_STATE = 1'b0,
        TEST_STATE  = 1'b1
    } state_t;

    state_t current_state, next_state;

    // ---- State register ----
    always_ff @(posedge clk) begin
        if (rst)
            current_state <= RESET_STATE;
        else
            current_state <= next_state;
    end

    // ---- Next state logic ----
    always_comb begin
        case (current_state)
            RESET_STATE: if (start) next_state = TEST_STATE; else next_state = RESET_STATE;
            TEST_STATE:  if (cout) next_state = RESET_STATE; else next_state = TEST_STATE;
            default:     next_state = RESET_STATE;
        endcase
    end

    // ---- Output logic (Moore FSM) ----
    always_comb begin
        case (current_state)
            RESET_STATE: begin
                NbarT = 1'b0;
                ld    = 1'b1;
            end
            TEST_STATE: begin
                NbarT = 1'b1;
                ld    = 1'b0;
            end
            default: begin
                NbarT = 1'b0;
                ld    = 1'b1;
            end
        endcase
    end

endmodule
