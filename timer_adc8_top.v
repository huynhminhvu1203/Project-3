module timer_adc8_top(
    input clk, input rst_n,
    input psel, input penable, input pwrite, input [3:0] paddr, input [7:0] pwdata,
    output [7:0] prdata, output irq, output pwm_out,
    output adc_sample, output [1:0] adc_ch, output [7:0] adc_dac, input adc_cmp
);
    wire tmr_en, tmr_oneshot, adc_en, start, pop, busy, eoc, miss, ovf, cmpp;
    wire [7:0] presc, load, cmp, cnt, smp, div, thr_lo, thr_hi, result;
    wire [1:0] trig_sel, ch_sel;
    wire full, empty, ovr;
    wire [3:0] level;
    wire [9:0] head;
    wire trig = ((trig_sel == 2'd1) && ovf) || ((trig_sel == 2'd2) && cmpp);

    apb_regs8 u_regs(
        .clk(clk), .rst_n(rst_n), .psel(psel), .penable(penable), .pwrite(pwrite),
        .paddr(paddr), .pwdata(pwdata), .prdata(prdata),
        .tmr_en(tmr_en), .tmr_oneshot(tmr_oneshot), .presc(presc), .load(load), .cmp(cmp),
        .cnt(cnt), .adc_en(adc_en), .start(start), .trig_sel(trig_sel), .ch_sel(ch_sel),
        .smp(smp), .div(div), .thr_lo(thr_lo), .thr_hi(thr_hi),
        .busy(busy), .level(level), .full(full), .empty(empty), .head(head), .pop(pop),
        .result(result), .ev_ovf(ovf), .ev_cmp(cmpp), .ev_eoc(eoc), .ev_ovr(ovr),
        .ev_miss(miss), .irq(irq)
    );
    timer8 u_timer(
        .clk(clk), .rst_n(rst_n), .en(tmr_en), .presc(presc), .load(load), .cmp(cmp),
        .cnt(cnt), .ovf(ovf), .cmp_pulse(cmpp), .pwm(pwm_out)
    );
    sar_adc_ctrl u_adc(
        .clk(clk), .rst_n(rst_n), .en(adc_en), .start(start), .trig(trig),
        .cont(trig_sel == 2'd3), .ch_sel(ch_sel), .smp(smp), .div(div), .cmp(adc_cmp),
        .busy(busy), .sample(adc_sample), .eoc(eoc), .miss(miss), .ch(adc_ch),
        .dac(adc_dac), .result(result)
    );
    sync_fifo #(.W(10), .D(8)) u_fifo(
        .clk(clk), .rst_n(rst_n), .push(eoc), .pop(pop), .din({adc_ch, result}),
        .dout(head), .full(full), .empty(empty), .ovr(ovr), .level(level)
    );
endmodule
