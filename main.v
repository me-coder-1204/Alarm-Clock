module fullClock(
	input clk, rst, b1, b2, b3, 
	output reg [7:0] pp, output reg [7:0] qq, output reg [7:0] rr, output reg [1:0] ex2, output reg timerbuzz, output reg alarmbuzz);

reg [7:0] hh, mm, ss;

reg [3:0] curState;

always @(posedge clk or posedge rst) begin
	if(rst) begin
		hh <= 0;
		mm <= 0;
		ss <= 0;
		ex2 <= 0;
		timerbuzz <= 0;
		alarmbuzz <= 0;
	end else begin
		ss <= (ss == 8'd59) ? 0 : ss + 1;
		mm <= (ss == 8'd59) ? ((mm == 8'd59) ? 0 : mm + 1) : mm;
		hh <= (ss == 8'd59) ? ((mm == 8'd59) ? ((hh == 8'd23) ? 0 : hh + 1) : hh) : hh;
	end
end

always @(posedge b1 or posedge rst) begin
	if (rst)
		curState <= 0;
	else if (b1)
		curState <= curState + 1;  //cycle through states when b1 pressed
end

//display time implementation

reg editState [1:0]
always @(*) begin
	case (curState) 
		0: begin pp = hh; qq = mm; rr = ss; ex2 = 2'b00; end
		1: begin pp = (hh<8'd13) ? hh : (hh-8'd12); qq = mm; rr = ss; ex2 = (hh>8'd12) ? 2'b11 : 2'b10; end
		3: begin 
		edit
			if(posedge b2) 
				

	endcase
end

endmodule
