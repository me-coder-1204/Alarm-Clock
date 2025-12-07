`timescale 1s/1ms

module digitalClockSystem_tb;
    // Inputs and outputs
    reg clk, rst, b1, b2, b3, b4;
    wire [7:0] pp, qq, rr;
    wire [1:0] ex2;
    wire timerBuzz, alarmBuzz;

    // State monitoring signals
    wire [2:0] current_mode = dut.curMode;
    wire [1:0] edit_state = dut.editState;
    wire [7:0] hours = dut.hh;
    wire [7:0] minutes = dut.mm;
    wire [7:0] seconds = dut.ss;
    wire [7:0] day = dut.dd;
    wire [7:0] month = dut.mon;
    wire [7:0] year = dut.yyyy;
    wire alarm_active = dut.clockAlarm.alarmActive;
    wire [2:0] timer_state = dut.clockTimer.state;

    // Instantiate the DUT
    digitalClockSystem dut(
        .clk(clk), .rst(rst), .b1(b1), .b2(b2), .b3(b3), .b4(b4),
        .pp(pp), .qq(qq), .rr(rr), .ex2(ex2),
        .timerBuzz(timerBuzz), .alarmBuzz(alarmBuzz)
    );

    // Clock generation
    initial begin
        clk = 0;
        forever #0.5 clk = ~clk;
    end

    // Test sequence
    initial begin
        // Initialize signals and generate VCD file
        $dumpfile("digitalclock.vcd");
        $dumpvars(0, digitalClockSystem_tb);
        
        // Reset sequence
        rst = 1; b1 = 0; b2 = 0; b3 = 0; b4 = 0;
        $display("--- SYSTEM RESET ---");
        #2; rst = 0; #1;
        
        // 24-hour mode display
        $display("--- 24-HOUR MODE DISPLAY ---");
        #5;
        
        // Switch to 12-hour mode
        $display("--- MODE CHANGE TO 12-HOUR ---");
        b1 = 1; #1; b1 = 0; #3;
        
        // Enter time edit mode
        $display("--- ENTER TIME EDIT MODE ---");
        b1 = 1; #1; b1 = 0; #2;
        
        // Edit hours
        $display("--- EDIT HOURS ---");
        repeat(3) begin b2 = 1; #1; b2 = 0; #2; end
        
        // Switch to minutes editing
        $display("--- SWITCH TO MINUTES EDITING ---");
        b3 = 1; #1; b3 = 0; #2;
        
        // Edit minutes
        $display("--- EDIT MINUTES ---");
        repeat(3) begin b2 = 1; #1; b2 = 0; #2; end
        
        // Switch to seconds editing
        $display("--- SWITCH TO SECONDS EDITING ---");
        b3 = 1; #1; b3 = 0; #2;
        
        // Edit seconds
        $display("--- EDIT SECONDS ---");
        repeat(3) begin b2 = 1; #1; b2 = 0; #2; end
        
        // Switch to date display mode
        $display("--- SWITCH TO DATE DISPLAY ---");
        b1 = 1; #1; b1 = 0; #3;
        
        // Enter date edit mode
        $display("--- ENTER DATE EDIT MODE ---");
        b1 = 1; #1; b1 = 0; #2;
        
        // Test invalid date scenario
        $display("--- TESTING INVALID DATE SCENARIO ---");
        // Set day to 30
        repeat(29) begin b2 = 1; #1; b2 = 0; #1; end
        $display("Day set to 30");
        #2;
        
        // Change month to February (should correct day)
        $display("--- CHANGING MONTH TO FEBRUARY ---");
        b3 = 1; #1; b3 = 0; #1; // Month edit
        repeat(1) begin b2 = 1; #1; b2 = 0; #1; end // February
        $display("Month set to February - check day correction");
        #5;
        
        // Switch to timer mode
        $display("--- SWITCHING TO TIMER MODE ---");
        b1 = 1; #1; b1 = 0; #1;
        #2;
        
        // Set and start timer
        $display("--- SETTING AND STARTING TIMER ---");
        b4 = 1; #1; b4 = 0; #2; // Set timer
        b4 = 1; #1; b4 = 0; #2; // Set timer
        b2 = 1; #1; b2 = 0; #2; // Start timer
        
        // Watch timer countdown
        $display("--- WATCHING TIMER COUNTDOWN ---");
        #123;
        
        // Switch to alarm mode
        $display("--- SWITCHING TO ALARM MODE ---");
        b1 = 1; #1; b1 = 0; #1;
        
        // Set alarm
        $display("--- SETTING ALARM ---");
        b3 = 1; #1; b3 = 0; #2;
        repeat(2) begin b4 = 1; #1; b4 = 0; #1; end
        b3 = 1; #1; b3 = 0; #2;
        repeat(7) begin b4 = 1; #1; b4 = 0; #1; end
        b3 = 1; #1; b3 = 0; #2;
        repeat(9) begin b4 = 1; #1; b4 = 0; #1; end
        
        // Activate alarm
        $display("--- ACTIVATING ALARM ---");
        b2 = 1; #1; b2 = 0; #5;
        
        // Wait for alarm trigger
        $display("--- WAITING FOR ALARM TRIGGER ---");
        b1 = 1; #1; b1 = 0; #2;
        #45;
        
        $display("Testbench completed.");
        $finish;
    end

    // Output monitoring
    initial begin
        $monitor("Mode=%0d | pp=%0d qq=%0d rr=%0d || timer=%d || alarm=%d", 
                 dut.curMode, pp, qq, rr, timerBuzz, alarmBuzz);
    end
endmodule

