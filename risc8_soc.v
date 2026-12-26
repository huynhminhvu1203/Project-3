module risc8_soc #(parameter IMEM_FILE = "soc_demo.hex")(
    input clk, input rst,
    output halted, output [7:0] pc_out,
    output irq, output pwm_out,
    output adc_sample, output [1:0] adc_ch, output [7:0] adc_dac, input adc_cmp
);
    wire io_cs, io_we;
    wire [3:0] io_addr;
    wire [7:0] io_wdata, io_rdata;
    risc8_5stage_core #(.IMEM_FILE(IMEM_FILE), .IO_ENABLE(1), .IO_PAGE(4'hF)) u_cpu(
        .clk(clk), .rst(rst), .halted(halted), .pc_out(pc_out),
        .flags_out(), .instr_done(),
        .io_cs(io_cs), .io_we(io_we), .io_addr(io_addr),
        .io_wdata(io_wdata), .io_rdata(io_rdata)
    );
    timer_adc8_cpu_if u_tadc(
        .clk(clk), .rst_n(~rst), .cs(io_cs), .we(io_we), .addr(io_addr),
        .wdata(io_wdata), .rdata(io_rdata), .irq(irq), .pwm_out(pwm_out),
        .adc_sample(adc_sample), .adc_ch(adc_ch), .adc_dac(adc_dac), .adc_cmp(adc_cmp)
    );
endmodule
