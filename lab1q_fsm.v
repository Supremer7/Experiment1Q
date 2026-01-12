`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Cal Poly CPE 233
// Engineer: [Your Name]
// 
// Create Date: 01/11/2026
// Module Name: lab1q_fsm
// Project Name: Lab Assignment Q - Prime Number Finder
// Description: FSM to control circuit that finds all prime numbers from two
//              16x32 ROMs, stores them in RAM, and finds the largest prime.
//              This version follows the standard FSM template structure.
//
// Dependencies: 
// 
// Revision:
// Revision 1.00 - File Created (01-11-2026)
//          1.01 - Updated to match FSM template style
//
// Additional Comments:
// - Uses combined next-state and output logic (template style)
// - All outputs defaulted at start of case statement
// - ROM_SEL derived from ROM_CNT[4] as wire
// 
//////////////////////////////////////////////////////////////////////////////////

module lab1q_fsm(
    input CLK,
    input BTN,
    input PRIME_DONE,
    input PRIME_VAL,
    input IS_GT,
    input [4:0] ROM_CNT,
    input [4:0] RAM_WR_CNT,
    input [4:0] RAM_RD_CNT,
    output reg cnt_clr,
    output reg cnt_up,
    output reg rom_rd_a,
    output reg rom_rd_b,
    output reg start_pc,
    output reg test_pc,
    output reg ram_we,
    output reg ram_wr_clr,
    output reg ram_wr_up,
    output reg ram_rd_clr,
    output reg ram_rd_up,
    output reg ram_addr_sel,
    output reg big_ld,
    output reg big_clr,
    output reg disp_sel_l,
    output reg disp_sel_r
);

    //- next state & present state variables
    reg [2:0] NS, PS; 
    
    //- bit-level state representations
    parameter [2:0] IDLE       = 3'b000,
                    INIT       = 3'b001,
                    READ_ROM   = 3'b010,
                    WAIT_PRIME = 3'b011,
                    PROCESS    = 3'b100,
                    FIND_MAX   = 3'b101,
                    DONE       = 3'b110;
    
    //- derived signal: ROM select (bit 4 of ROM counter)
    wire ROM_SEL;
    assign ROM_SEL = ROM_CNT[4];  // 0 = ROM A, 1 = ROM B
    
    //------------------------------------------------------
    //- model the state registers
    //------------------------------------------------------
    always @ (posedge CLK)
        PS <= NS; 
    
    //------------------------------------------------------
    //- model the next-state and output decoders
    //------------------------------------------------------
    always @ (BTN, PRIME_DONE, PRIME_VAL, IS_GT, ROM_CNT, RAM_WR_CNT, RAM_RD_CNT, PS, ROM_SEL)
    begin
        //- assign default values to all outputs
        cnt_clr = 0;
        cnt_up = 0;
        rom_rd_a = 0;
        rom_rd_b = 0;
        start_pc = 0;
        test_pc = 0;
        ram_we = 0;
        ram_wr_clr = 0;
        ram_wr_up = 0;
        ram_rd_clr = 0;
        ram_rd_up = 0;
        ram_addr_sel = 0;
        big_ld = 0;
        big_clr = 0;
        disp_sel_l = 0;
        disp_sel_r = 0;
        
        case(PS)
            //------------------------------------------
            IDLE:
            begin
                // Wait for button press
                if (BTN == 1)
                    NS = INIT; 
                else
                    NS = IDLE;
            end
            
            //------------------------------------------
            INIT:
            begin
                // Clear all counters and big_prime register
                cnt_clr = 1;
                ram_wr_clr = 1;
                ram_rd_clr = 1;
                big_clr = 1;
                NS = READ_ROM;  // Unconditional transition
            end
            
            //------------------------------------------
            READ_ROM:
            begin
                // Enable appropriate ROM based on ROM_SEL
                if (ROM_SEL == 0)
                    rom_rd_a = 1;  // Read from ROM A (addresses 0-15)
                else
                    rom_rd_b = 1;  // Read from ROM B (addresses 16-31)
                
                // Start prime checker in test mode
                start_pc = 1;
                test_pc = 1;
                NS = WAIT_PRIME;  // Unconditional transition
            end
            
            //------------------------------------------
            WAIT_PRIME:
            begin
                // Keep test mode enabled while waiting
                test_pc = 1;
                
                if (PRIME_DONE == 1)
                    NS = PROCESS;
                else
                    NS = WAIT_PRIME;
            end
            
            //------------------------------------------
            PROCESS:
            begin
                // Always increment ROM counter
                cnt_up = 1;
                
                // If current value is prime, write to RAM and increment RAM counter
                if (PRIME_VAL == 1) 
                begin
                    ram_we = 1;
                    ram_wr_up = 1;
                end
                
                // Check if done with all ROM values
                if (ROM_CNT == 5'd31)
                    NS = FIND_MAX;  // Done with all 32 ROM values
                else
                    NS = READ_ROM;  // Continue to next ROM value
            end
            
            //------------------------------------------
            FIND_MAX:
            begin
                // Use read address for RAM
                ram_addr_sel = 1;
                
                // Increment RAM read counter
                ram_rd_up = 1;
                
                // If current RAM value is greater than stored max, update max
                if (IS_GT == 1)
                    big_ld = 1;
                
                // Display current RAM value being examined
                disp_sel_r = 1;
                
                // Check if done scanning RAM
                if (RAM_RD_CNT == 5'd31)
                    NS = DONE;  // Done scanning RAM
                else
                    NS = FIND_MAX;  // Continue scanning
            end
            
            //------------------------------------------
            DONE:
            begin
                // Use read address for RAM
                ram_addr_sel = 1;
                
                // Display "02" on left (number of ROMs)
                disp_sel_l = 1;
                
                // Display biggest prime on right
                disp_sel_r = 1;
                
                // Wait for button press to restart
                if (BTN == 1)
                    NS = INIT;  // Restart on button press
                else
                    NS = DONE;
            end
            
            //------------------------------------------
            default: 
                NS = IDLE;
            
        endcase
    end

endmodule