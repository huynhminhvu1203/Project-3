module sar_adc_ctrl(
    input clk, input rst_n, input en, input start, input trig, input cont,
    input [1:0] ch_sel, input [7:0] smp, input [7:0] div, input cmp,
    output reg busy, output reg sample, output reg eoc, output reg miss,
    output reg [1:0] ch, output reg [7:0] dac, output reg [7:0] result
);
    localparam IDLE = 2'd0, SMP = 2'd1, CNV = 2'd2;
    reg [1:0] st;
    reg [7:0] dc, sc;
    reg [2:0] bi;
    wire step = (dc == div);
    wire req = start | trig;
    wire [7:0] nxt = cmp ? dac : (dac & ~(8'd1 << bi));
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            st <= IDLE; busy <= 0; sample <= 0; eoc <= 0; miss <= 0;
            ch <= 0; dac <= 0; result <= 0; dc <= 0; sc <= 0; bi <= 0;
        end else begin
            eoc <= 0;
            miss <= busy && req;
            if (!en) begin
                st <= IDLE; busy <= 0; sample <= 0; dac <= 0; dc <= 0;
            end else case (st)
                IDLE: begin
                    dc <= 0;
                    if (req || cont) begin
                        st <= SMP; busy <= 1; sample <= 1;
                        ch <= ch_sel; sc <= smp;
                    end
                end
                SMP: begin
                    if (step) begin
                        dc <= 0;
                        if (sc == 0) begin
                            sample <= 0; st <= CNV; bi <= 3'd7; dac <= 8'h80;
                        end else sc <= sc - 8'd1;
                    end else dc <= dc + 8'd1;
                end
                CNV: begin
                    if (step) begin
                        dc <= 0;
                        if (bi == 0) begin
                            result <= nxt; dac <= 0; eoc <= 1; busy <= 0; st <= IDLE;
                        end else begin
                            dac <= nxt | (8'd1 << (bi - 3'd1));
                            bi <= bi - 3'd1;
                        end
                    end else dc <= dc + 8'd1;
                end
                default: st <= IDLE;
            endcase
        end
    end
endmodule
