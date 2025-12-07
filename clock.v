module digitalClockSystem(
    input clk, rst, b1, b2, b3, b4,
    output reg [7:0] pp, qq, rr, 
    output reg [1:0] ex2, 
    output reg timerBuzz, alarmBuzz
);
    // Operating modes
    parameter MODE_24H = 3'd0, MODE_12H = 3'd1, MODE_EDIT_TIME = 3'd2;
    parameter MODE_DATE = 3'd3, MODE_EDIT_DATE = 3'd4, MODE_TIMER = 3'd5;
    parameter MODE_ALARM = 3'd6;

    // Time and date registers
    reg [7:0] hh, mm, ss;
    reg [7:0] dd, mon, yyyy;
    
    // State registers
    reg [2:0] curMode;
    reg [1:0] editState;
    
    // Timer and alarm signals
    wire [7:0] timerPp, timerQq, timerRr;
    wire timerBuzzer;
    wire [7:0] alarmPp, alarmQq, alarmRr;
    wire alarmBuzzer;
    
    // Button edge detection
    reg b1Prev, b2Prev, b3Prev, b4Prev;
    wire b1Posedge = b1 & ~b1Prev;
    wire b2Posedge = b2 & ~b2Prev;
    wire b3Posedge = b3 & ~b3Prev;
    wire b4Posedge = b4 & ~b4Prev;

    // Button edge detection
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            b1Prev <= 0; b2Prev <= 0; b3Prev <= 0; b4Prev <= 0;
        end else begin
            b1Prev <= b1; b2Prev <= b2; b3Prev <= b3; b4Prev <= b4;
        end
    end

    // Main state machine
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            hh <= 0; mm <= 0; ss <= 0;
            dd <= 1; mon <= 1; yyyy <= 20; // Jan 1, 2020
            curMode <= MODE_24H;
            editState <= 0;
            timerBuzz <= 0;
            alarmBuzz <= 0;
        end else begin
            // Mode cycling with b1
            if(b1Posedge)
                curMode <= (curMode == MODE_ALARM) ? MODE_24H : curMode + 1;

            // Time edit mode handling
            if(curMode == MODE_EDIT_TIME) begin
                case(editState)
                    0: if(b2Posedge) hh <= (hh == 23) ? 0 : hh + 1;
                    1: if(b2Posedge) mm <= (mm == 59) ? 0 : mm + 1;
                    2: if(b2Posedge) ss <= (ss == 59) ? 0 : ss + 1;
                endcase
                if(b3Posedge) editState <= (editState == 2) ? 0 : editState + 1;
            end
            
            // Date edit mode handling
            if(curMode == MODE_EDIT_DATE) begin
                case(editState)
                    0: if(b2Posedge) begin 
                        case(mon)
                            2: begin // February
                                if(yyyy == 20 || yyyy == 24)
                                    dd <= (dd == 29) ? 1 : dd + 1;
                                else
                                    dd <= (dd == 28) ? 1 : dd + 1;
                            end
                            4,6,9,11: dd <= (dd == 30) ? 1 : dd + 1; // 30 days
                            default: dd <= (dd == 31) ? 1 : dd + 1; // 31 days
                        endcase
                    end
                    1: if(b2Posedge) begin
                        mon <= (mon == 12) ? 1 : mon + 1; // Edit month
                        
                        // Validate day when changing month
                        case((mon == 12) ? 1 : mon + 1)
                            2: begin // February
                                if(yyyy == 20 || yyyy == 24) begin // Leap year
                                    if(dd > 29) dd <= 29;
                                end else begin
                                    if(dd > 28) dd <= 28;
                                end
                            end
                            4,6,9,11: begin // 30-day months
                                if(dd > 30) dd <= 30;
                            end
                            // 31-day months need no adjustment
                        endcase
                    end
                    2: if(b2Posedge) yyyy <= (yyyy == 25) ? 20 : yyyy + 1; // Edit year
                endcase
                if(b3Posedge) editState <= (editState == 2) ? 0 : editState + 1;
            end

            // Normal time increment
            if(curMode != MODE_EDIT_TIME && curMode != MODE_EDIT_DATE) begin
                ss <= (ss == 8'd59) ? 0 : ss + 1;
                mm <= (ss == 8'd59) ? ((mm == 8'd59) ? 0 : mm + 1) : mm;
                hh <= (ss == 8'd59) ? ((mm == 8'd59) ? ((hh == 8'd23) ? 0 : hh + 1) : hh) : hh;
               
                // Date update at midnight
                if(ss == 8'd59 && mm == 8'd59 && hh == 8'd23) begin
                    case(mon)
                        1,3,5,7,8,10,12: begin // 31 days
                            if(dd == 31) begin
                                dd <= 1;
                                if(mon == 12) begin
                                    mon <= 1;
                                    if(yyyy == 25) // 2025 limit
                                        yyyy <= 20; // Reset to 2020
                                    else
                                        yyyy <= yyyy + 1;
                                end else
                                    mon <= mon + 1;
                            end else
                                dd <= dd + 1;
                        end
                        4,6,9,11: begin // 30 days
                            if(dd == 30) begin
                                dd <= 1;
                                mon <= mon + 1;
                            end else
                                dd <= dd + 1;
                        end
                        2: begin // February with leap year logic
                            if((yyyy == 20 || yyyy == 24) && dd == 29) begin
                                dd <= 1;
                                mon <= mon + 1;
                            end else if((yyyy != 20 && yyyy != 24) && dd == 28) begin
                                dd <= 1;
                                mon <= mon + 1;
                            end else
                                dd <= dd + 1;
                        end
                    endcase
                end
            end

            timerBuzz <= timerBuzzer;
            alarmBuzz <= alarmBuzzer;
        end
    end

    // Timer module instantiation
    timer clockTimer(
        .clk(clk), .rst(rst), 
        .b4(curMode == MODE_TIMER ? b4 : 1'b0), 
        .b3(curMode == MODE_TIMER ? b3 : 1'b0), 
        .b2(curMode == MODE_TIMER ? b2 : 1'b0),
        .timerBuzzer(timerBuzzer), .pp(timerPp), .qq(timerQq), .rr(timerRr)
    );

    // Alarm module instantiation
    alarm clockAlarm(
        .clk(clk), .rst(rst), 
        .hh(hh), .mm(mm), .ss(ss), .ex2(ex2),
        .b2(curMode == MODE_ALARM ? b2 : 1'b0), 
        .b3(curMode == MODE_ALARM ? b3 : 1'b0), 
        .b4(curMode == MODE_ALARM ? b4 : 1'b0),
        .alarmBuzzer(alarmBuzzer), .pp(alarmPp), .qq(alarmQq), .rr(alarmRr)
    );

    // Display output generation
    always @(*) begin
        case(curMode)
            MODE_24H: begin 
                pp = hh; qq = mm; rr = ss; ex2 = 2'b00;
            end
            
            MODE_12H: begin
                pp = (hh==0) ? 8'd12 : ((hh>12) ? (hh-8'd12) : hh);
                qq = mm; rr = ss;
                ex2 = (hh>=12) ? 2'b11 : 2'b10; // PM : AM
            end
            
            MODE_EDIT_TIME: begin
                pp = hh; qq = mm; rr = ss;
                ex2 = {1'b0, editState[0]};
            end
            
            MODE_DATE: begin
                editState = 0;
                pp = dd; qq = mon; rr = yyyy;
                ex2 = 2'b01;
            end
            
            MODE_EDIT_DATE: begin
                pp = dd; qq = mon; rr = yyyy;
                ex2 = {1'b1, editState[0]};
            end
            
            MODE_TIMER: begin 
                editState = 0;
                pp = timerPp; qq = timerQq; rr = timerRr;
                ex2 = 2'b00;
            end
            
            MODE_ALARM: begin
                pp = alarmPp; qq = alarmQq; rr = alarmRr;
                ex2 = 2'b00;
            end
            
            default: begin
                pp = hh; qq = mm; rr = ss;
                ex2 = 2'b00;
            end
        endcase
    end
endmodule

module alarm(
    input clk, rst,
    input [7:0] hh, mm, ss,  // System time
    input [1:0] ex2,         // Time mode
    input b2, b3, b4,        // Control buttons
    output reg alarmBuzzer,  // Alarm sound
    output [7:0] pp, qq, rr  // Display outputs
);
    // Alarm states
    parameter DISPLAY = 2'b00;
    parameter EDIT_HR = 2'b01;
    parameter EDIT_MIN = 2'b10;
    parameter EDIT_SEC = 2'b11;

    // Registers
    reg [1:0] state;
    reg [7:0] alarmHH, alarmMM, alarmSS;
    reg alarmActive;
    
    // Button edge detection
    reg b2Prev, b3Prev, b4Prev;
    wire b2Posedge = b2 & ~b2Prev;
    wire b3Posedge = b3 & ~b3Prev;
    wire b4Posedge = b4 & ~b4Prev;

    always @(posedge clk or posedge rst) begin
        if(rst) begin
            state <= DISPLAY;
            alarmHH <= 1;
            alarmMM <= 0;
            alarmSS <= 0;
            alarmBuzzer <= 0;
            alarmActive <= 0;
            b2Prev <= 0;
            b3Prev <= 0;
            b4Prev <= 0;
        end else begin
            b2Prev <= b2;
            b3Prev <= b3;
            b4Prev <= b4;
            
            // Button functionality
            if(b2Posedge) begin
                if(state == DISPLAY) begin
                    alarmActive <= ~alarmActive;
                    if(alarmBuzzer) alarmBuzzer <= 0;
                end else begin
                    state <= DISPLAY;
                    alarmActive <= 1; // Auto-activate alarm after setting
                end
            end
            
            if(b3Posedge) begin
                case(state)
                    DISPLAY: state <= EDIT_HR;
                    EDIT_HR: state <= EDIT_MIN;
                    EDIT_MIN: state <= EDIT_SEC;
                    EDIT_SEC: state <= EDIT_HR;
                endcase
            end
            
            if(b4Posedge) begin
                case(state)
                    EDIT_HR: alarmHH <= (alarmHH == 23) ? 0 : alarmHH + 1;
                    EDIT_MIN: alarmMM <= (alarmMM == 59) ? 0 : alarmMM + 1;
                    EDIT_SEC: alarmSS <= (alarmSS == 59) ? 0 : alarmSS + 1;
                endcase
            end
            
            // Alarm trigger detection
            if(alarmActive && !alarmBuzzer) begin
                if(alarmHH == hh && alarmMM == mm && alarmSS == ss) begin
                    alarmBuzzer <= 1;
                end
            end
        end
    end

    assign pp = alarmHH;
    assign qq = alarmMM;
    assign rr = alarmSS;
endmodule

module timer(
    input clk, rst, b4, b3, b2,
    output reg timerBuzzer,
    output [7:0] pp, qq, rr
);
    // Timer states
    parameter s0 = 3'b000; // Reset
    parameter s1 = 3'b001; // Setup minutes
    parameter s2 = 3'b011; // Setup seconds
    parameter s3 = 3'b010; // Countdown active
    parameter s4 = 3'b110; // Alarm triggered

    reg [2:0] state, nextState;
    reg [7:0] mm, ss;
    
    // Next state logic
    always @(*) begin
        case(state)
            s0: nextState = s1;
            s1: begin
                if(b2) nextState = s3;
                else if(b3) nextState = s2;
                else nextState = s1;
            end
            s2: begin
                if(b2) nextState = s3;
                else if(b3) nextState = s1;
                else nextState = s2;
            end
            s3: nextState = b2 ? s1 : s3;
            s4: nextState = b2 ? s0 : s4;
            default: nextState = s0;
        endcase
    end

    // Timer operation
    always @(posedge clk or posedge rst) begin
        if(rst) begin
            mm = 0; ss = 0;
            state = s1;
            timerBuzzer = 1'b0;
        end
        else begin
            state = nextState;
            case(state)
                s0: begin
                    mm = 0; ss = 0;
                    timerBuzzer = 1'b0;
                    state = s1;
                end
                s1: begin
                    if(b4) begin
                        mm = (mm==9) ? 0 : mm+1; // Max 10 min
                    end
                end
                s2: begin
                    if(b4) begin
                        mm = (ss==59) ? (mm==9 ? 0 : mm+1) : mm;
                        ss = (ss==59) ? 0 : ss+1;
                    end
                end
                s3: begin
                    mm = (ss==0) ? ((mm==0) ? 0 : mm-1) : mm;
                    ss = (ss==0) ? 59 : ss-1;
                    if(mm==0 && ss==0)
                        state = s4;
                end
                s4: timerBuzzer = 1;
            endcase
        end
    end

    assign pp = 0;
    assign qq = mm;
    assign rr = ss;
endmodule

