module timer_adc8_cpu_if(
    input clk, input rst_n, input cs, input we, input [3:0] addr,
    input [7:0] wdata, output [7:0] rdata, output irq, output pwm_out,
    output adc_sample, output [1:0] adc_ch, output [7:0] adc_dac, input adc_cmp
);
    wire [7:0] prdata;
    timer_adc8_top u_periph(
        .clk(clk), .rst_n(rst_n), .psel(cs), .penable(cs), .pwrite(we),
        .paddr(addr), .pwdata(wdata), .prdata(prdata), .irq(irq), .pwm_out(pwm_out),
        .adc_sample(adc_sample), .adc_ch(adc_ch), .adc_dac(adc_dac), .adc_cmp(adc_cmp)
    );
    assign rdata = cs ? prdata : 8'h00;
endmodule
