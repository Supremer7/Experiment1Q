`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: Cal Poly CPE 233
// Engineer: [Your Name]
// 
// Create Date: 01/11/2026
// Module Name: EXP1Q_CKT
// Project Name: Lab Assignment Q - Prime Number Finder
// Description: Top-level module that finds all prime numbers from two 16x32 ROMs,
//              stores them in RAM, and finds the largest prime number.
//
// Inputs:
//   CLK - System clock
//   BTN - Button to start/restart operation
//
// Outputs:
//   SEGS[7:0]          - Seven segment display segments
//   ANS[3:0]           - Seven segment display anodes
//   LEDS_ROM_ADDR[4:0] - LEDs showing current ROM address
//   LEDS_RAM_ADDR[4:0] - LEDs showing next RAM write address
//
//////////////////////////////////////////////////////////////////////////////////

module EXP1Q_CKT(
    input CLK,
    input BTN,
    output [7:0] SEGS,
    output [3:0] ANS,
    output [4:0] LEDS_ROM_ADDR,
    output [4:0] LEDS_RAM_ADDR
);

    //------------------------------------------------------
    // Internal Signals
    //------------------------------------------------------
    
    // Clock signals
    wire slow_clk;              // Divided clock for 7-segment display
    
    // ROM counter signals
    wire [4:0] rom_addr_cnt;    // 5-bit ROM address counter (0-31)
    wire [3:0] rom_addr;        // 4-bit address for ROM (0-15)
    wire ROM_SEL;               // ROM select (bit 4 of rom_addr_cnt)
    
    // ROM signals
    wire [31:0] roma_data;      // Data from ROM A
    wire [31:0] romb_data;      // Data from ROM B
    wire [31:0] rom_data;       // Selected ROM data (from MUX)
    
    // Prime checker signals
    wire pc_done;               // Prime checker done signal
    wire pc_prime;              // Prime checker result
    
    // RAM address signals
    wire [4:0] ram_wr_addr;     // RAM write address counter
    wire [4:0] ram_rd_addr;     // RAM read address counter
    wire [4:0] ram_addr;        // Selected RAM address (from MUX)
    
    // RAM data signals
    wire [31:0] ram_data_out;   // Data read from RAM
    
    // Comparison signals
    wire is_greater;            // Comparator output (RAM_data > big_prime)
    wire [31:0] big_prime;      // Largest prime found
    
    // Display signals
    wire [7:0] left_disp;       // Left display value
    wire [7:0] right_disp;      // Right display value
    
    // FSM control signals
    wire cnt_clr;               // Clear ROM counter
    wire cnt_up;                // Increment ROM counter
    wire rom_rd_a;              // Read enable for ROM A
    wire rom_rd_b;              // Read enable for ROM B
    wire start_pc;              // Start prime checker
    wire test_pc;               // Test mode for prime checker
    wire ram_we;                // RAM write enable
    wire ram_wr_clr;            // Clear RAM write counter
    wire ram_wr_up;             // Increment RAM write counter
    wire ram_rd_clr;            // Clear RAM read counter
    wire ram_rd_up;             // Increment RAM read counter
    wire ram_addr_sel;          // RAM address MUX select
    wire big_ld;                // Load big_prime register
    wire big_clr;               // Clear big_prime register
    wire disp_sel_l;            // Left display MUX select
    wire disp_sel_r;            // Right display MUX select
    
    //------------------------------------------------------
    // Derived Signals
    //------------------------------------------------------
    
    // Extract ROM address (lower 4 bits) and ROM select (bit 4)
    assign rom_addr = rom_addr_cnt[3:0];
    assign ROM_SEL = rom_addr_cnt[4];
    
    // Connect LEDs to counters
    assign LEDS_ROM_ADDR = rom_addr_cnt;
    assign LEDS_RAM_ADDR = ram_wr_addr;
    
    //------------------------------------------------------
    // Module Instantiations
    //------------------------------------------------------
    
    // [1] Clock Divider for 7-Segment Display
    clk_2n_div_test #(.n(26)) CLOCK_DIVIDER (
        .clockin(CLK),
        .fclk_only(1'b0),      // 0 = use divided clock
        .clockout(slow_clk)
    );
    
    // [2] ROM Address Counter (5-bit: 0-31)
    cntr_up_clr_nb #(.n(5)) ROM_COUNTER (
        .clk(CLK),
        .clr(cnt_clr),
        .up(cnt_up),
        .ld(1'b0),             // Not using load function
        .D(5'b00000),          // Load value (unused)
        .count(rom_addr_cnt),
        .rco()                 // Terminal count output (unused)
    );
    
    // [3] ROM A (16 x 32-bit)
    ROM_16x32_exp1q_a ROM_A (
        .addr(rom_addr),
        .data(roma_data),
        .rd_en(rom_rd_a)
    );
    
    // [4] ROM B (16 x 32-bit)
    ROM_16x32_exp1q_b ROM_B (
        .addr(rom_addr),
        .data(romb_data),
        .rd_en(rom_rd_b)
    );
    
    // [5] ROM Data MUX (selects between ROM A and ROM B)
    mux_2t1_nb #(.n(32)) ROM_DATA_MUX (
        .D0(roma_data),
        .D1(romb_data),
        .SEL(ROM_SEL),
        .D_OUT(rom_data)
    );
    
    // [6] Prime Number Checker
    prime_num_check PRIME_CHECKER (
        .clk(CLK),
        .start(start_pc),
        .test(test_pc),
        .num(rom_data[9:0]),    // Only use lower 10 bits
        .DONE(pc_done),
        .PRIME(pc_prime)
    );
    
    // [7] RAM Write Address Counter (5-bit: 0-31)
    cntr_up_clr_nb #(.n(5)) RAM_WR_COUNTER (
        .clk(CLK),
        .clr(ram_wr_clr),
        .up(ram_wr_up),
        .ld(1'b0),             // Not using load function
        .D(5'b00000),          // Load value (unused)
        .count(ram_wr_addr),
        .rco()                 // Terminal count output (unused)
    );
    
    // [8] RAM Read Address Counter (5-bit: 0-31)
    cntr_up_clr_nb #(.n(5)) RAM_RD_COUNTER (
        .clk(CLK),
        .clr(ram_rd_clr),
        .up(ram_rd_up),
        .ld(1'b0),             // Not using load function
        .D(5'b00000),          // Load value (unused)
        .count(ram_rd_addr),
        .rco()                 // Terminal count output (unused)
    );
    
    // [9] RAM Address MUX (selects between write and read addresses)
    mux_2t1_nb #(.n(5)) RAM_ADDR_MUX (
        .D0(ram_wr_addr),
        .D1(ram_rd_addr),
        .SEL(ram_addr_sel),
        .D_OUT(ram_addr)
    );
    
    // [10] RAM (32 x 32-bit single port)
    ram_single_port #(.n(5), .m(32)) PRIME_RAM (
        .clk(CLK),
        .we(ram_we),
        .addr(ram_addr),
        .data_in(rom_data),
        .data_out(ram_data_out)
    );
    
    // [11] Biggest Prime Register (32-bit)
    reg_nb #(.n(32)) BIG_PRIME_REG (
        .clk(CLK),
        .clr(big_clr),
        .ld(big_ld),
        .data_in(ram_data_out),
        .data_out(big_prime)
    );
    
    // [12] Comparator (checks if RAM value > current max)
    comp_nb #(.n(32)) GT_COMP (
        .a(ram_data_out),
        .b(big_prime),
        .gt(is_greater),
        .eq(),              // Not used
        .lt()               // Not used
    );
    
    // [13] Left Display MUX (ROM address or "02")
    mux_2t1_nb #(.n(8)) DISP_LEFT_SEG_MUX (
        .D0({3'b000, rom_addr_cnt}),  // ROM address (padded to 8 bits)
        .D1(8'h02),                    // Display "02" in final state
        .SEL(disp_sel_l),
        .D_OUT(left_disp)
    );
    
    // [14] Right Display MUX (ROM value or biggest prime)
    mux_2t1_nb #(.n(8)) DISP_RIGHT_SEG_MUX (
        .D0(rom_data[7:0]),           // Current ROM value (lower 8 bits)
        .D1(big_prime[7:0]),          // Biggest prime (lower 8 bits)
        .SEL(disp_sel_r),
        .D_OUT(right_disp)
    );
    
    // [15] Seven Segment Display Driver
    univ_sseg SEVEN_SEG (
        .clk(slow_clk),
        .cnt1({6'b000000, left_disp}),  // Left display (14-bit input required)
        .cnt2({1'b0, right_disp[6:0]}), // Right display (7-bit input required)
        .valid(1'b1),          // Display is always valid
        .dp_en(1'b0),          // No decimal point
        .dp_sel(2'b00),        // Decimal point position (not used)
        .mod_sel(2'b01),       // Mode 01: display two counts [0,99]
        .sign(1'b0),           // No minus sign
        .ssegs(SEGS),          // Segment outputs
        .disp_en(ANS)          // Display enable (anodes)
    );
    
    // [16] FSM (Main Controller)
    lab1q_fsm FSM (
        .CLK(CLK),
        .BTN(BTN),
        .PRIME_DONE(pc_done),
        .PRIME_VAL(pc_prime),
        .IS_GT(is_greater),
        .ROM_CNT(rom_addr_cnt),
        .RAM_WR_CNT(ram_wr_addr),
        .RAM_RD_CNT(ram_rd_addr),
        .cnt_clr(cnt_clr),
        .cnt_up(cnt_up),
        .rom_rd_a(rom_rd_a),
        .rom_rd_b(rom_rd_b),
        .start_pc(start_pc),
        .test_pc(test_pc),
        .ram_we(ram_we),
        .ram_wr_clr(ram_wr_clr),
        .ram_wr_up(ram_wr_up),
        .ram_rd_clr(ram_rd_clr),
        .ram_rd_up(ram_rd_up),
        .ram_addr_sel(ram_addr_sel),
        .big_ld(big_ld),
        .big_clr(big_clr),
        .disp_sel_l(disp_sel_l),
        .disp_sel_r(disp_sel_r)
    );

endmodule