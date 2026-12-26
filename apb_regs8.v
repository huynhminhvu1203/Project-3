module apb_regs8(
    input clk, input rst_n,
    input psel, input penable, input pwrite, input [3:0] paddr, input [7:0] pwdata,
    output reg [7:0] prdata,
    output reg tmr_en, output reg tmr_oneshot,
    output reg [7:0] presc, output reg [7:0] load, output reg [7:0] cmp,
    input [7:0] cnt,
    output reg adc_en, output start, output reg [1:0] trig_sel, output reg [1:0] ch_sel,
    output reg [7:0] smp, output reg [7:0] div, output reg [7:0] thr_lo, output reg [7:0] thr_hi,
    input busy, input [3:0] level, input full, input empty, input [9:0] head,
    output pop,
    input [7:0] result,
    input ev_ovf, input ev_cmp, input ev_eoc, input ev_ovr, input ev_miss,
    output irq
);
    reg [5:0] irq_en, irq_stat;
    reg start_p;
    wire acc = psel && penable;
    wire wr = acc && pwrite;
    wire ev_wd = ev_eoc && ((result < thr_lo) || (result > thr_hi));
    wire [5:0] ev = {ev_miss, ev_ovr, ev_wd, ev_eoc, ev_cmp, ev_ovf};
    wire [5:0] clr = (wr && paddr == 4'hE) ? pwdata[5:0] : 6'd0;
    assign start = start_p;
    assign pop = acc && !pwrite && (paddr == 4'hA) && !empty;
    assign irq = |(irq_stat & irq_en);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tmr_en <= 0; tmr_oneshot <= 0; presc <= 0; load <= 8'hFF; cmp <= 8'h80;
            adc_en <= 0; trig_sel <= 0; ch_sel <= 0; smp <= 8'h04; div <= 0;
            thr_lo <= 0; thr_hi <= 8'hFF; irq_en <= 0; irq_stat <= 0; start_p <= 0;
        end else begin
            start_p <= 0;
            if (wr) case (paddr)
                4'h0: begin tmr_en <= pwdata[0]; tmr_oneshot <= pwdata[1]; end
                4'h1: presc <= pwdata;
                4'h2: load <= pwdata;
                4'h3: cmp <= pwdata;
                4'h5: begin adc_en <= pwdata[0]; start_p <= pwdata[1];
                            trig_sel <= pwdata[3:2]; ch_sel <= pwdata[5:4]; end
                4'h6: smp <= pwdata;
                4'h7: div <= pwdata;
                4'h8: thr_lo <= pwdata;
                4'h9: thr_hi <= pwdata;
                4'hD: irq_en <= pwdata[5:0];
                default: ;
            endcase
            if (ev_ovf && tmr_oneshot) tmr_en <= 0;
            irq_stat <= (irq_stat & ~clr) | ev;
        end
    end
    always @* begin
        case (paddr)
            4'h0: prdata = {6'b0, tmr_oneshot, tmr_en};
            4'h1: prdata = presc;
            4'h2: prdata = load;
            4'h3: prdata = cmp;
            4'h4: prdata = cnt;
            4'h5: prdata = {2'b0, ch_sel, trig_sel, 1'b0, adc_en};
            4'h6: prdata = smp;
            4'h7: prdata = div;
            4'h8: prdata = thr_lo;
            4'h9: prdata = thr_hi;
            4'hA: prdata = empty ? 8'h00 : head[7:0];
            4'hB: prdata = {~empty, 5'b0, head[9:8]};
            4'hC: prdata = {1'b0, busy, full, empty, level};
            4'hD: prdata = {2'b0, irq_en};
            4'hE: prdata = {2'b0, irq_stat};
            4'hF: prdata = 8'hA8;
        endcase
    end
endmodule
